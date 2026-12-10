# Monthly Actions usage included in each GitHub plan: compute in US dollars,
# artifact storage in GB. https://docs.github.com/billing/reference/product-usage-included
const included = {
    free: {compute: 12, storage: 0.5}
    pro: {compute: 18, storage: 1}
    team: {compute: 18, storage: 2}
    enterprise: {compute: 300, storage: 50}
}

# Run gh, turning a failure into an error that shows its message.
def --wrapped gh-call [...args: string] {
    let result = (^gh ...$args | complete)
    if $result.exit_code != 0 {
        error make {msg: ($result.stderr | str trim)}
    }
    $result.stdout
}

# The number of hours in a month, which turns GB-hours of storage into GB.
export def hours-in-month [year: int, month: int]: nothing -> int {
    let start = ($'($year)-($month | fill --alignment right --character '0' --width 2)-01' | into datetime)
    let next = if $month == 12 { $'($year + 1)-01-01' } else { $'($year)-($month + 1 | fill --alignment right --character '0' --width 2)-01' }
    ($next | into datetime) - $start | $in / 1hr | into int
}

def sum-of [field: string]: list -> float {
    reduce --fold 0.0 {|item, sum| $sum + ($item | get $field) }
}

# The usage of items from the billing usage report: runner minutes and their cost
# (compute), artifact storage in GB, and the cost before and after discounts.
# Storage is given in GB-hours, which add up to GB over the hours of the month.
export def totals [items: list, hours: int]: nothing -> record<minutes: int, compute: float, storage: float, cost: float, billed: float> {
    let runs = ($items | where {|item| ($item.unitType | str lowercase) == minutes })
    let storage = ($items | where {|item| ($item.sku | str lowercase | str replace --all '_' ' ') == 'actions storage' })
    {
        minutes: ($runs | sum-of quantity | math round | into int)
        compute: ($runs | sum-of grossAmount)
        storage: (($storage | sum-of quantity) / $hours)
        cost: ($items | sum-of grossAmount)
        billed: ($items | sum-of netAmount)
    }
}

# A number with two decimals and a dot as decimal separator, whatever the locale.
def decimal [value: number]: nothing -> string {
    let hundredths = ($value * 100 | math round | into int)
    $'($hundredths // 100).($hundredths mod 100 | fill --alignment right --character '0' --width 2)'
}

# An amount in US dollars, as GitHub shows it.
export def dollars [amount: number]: nothing -> string {
    $'$(decimal $amount)'
}

def gigabytes [amount: number]: nothing -> filesize {
    $amount * 1GB | into int | into filesize
}

def share [used: number, limit: number]: nothing -> string {
    $'($used / $limit * 100 | math round)%'
}

# How much of the usage included in a plan the private repositories of an account
# took, given their compute cost and storage in GB. Public repositories do not count.
export def quota [plan: string, compute: float, storage: float]: nothing -> record {
    let limit = ($included | get -o $plan)
    if $limit == null {
        return {compute: (dollars $compute), storage: $'(decimal $storage) GB', exceeded: $'unknown for the ($plan) plan'}
    }
    {
        compute: $'(dollars $compute) of (dollars $limit.compute) (share $compute $limit.compute)'
        storage: $'(decimal $storage) GB of (decimal $limit.storage) GB (share $storage $limit.storage)'
        exceeded: ($compute >= $limit.compute or $storage >= $limit.storage)
    }
}

# Totals as shown to the user.
def display [usage: record]: nothing -> record {
    {
        minutes: $usage.minutes
        storage: (gigabytes $usage.storage)
        cost: (dollars $usage.cost)
        billed: (dollars $usage.billed)
    }
}

# The usage of each repository of an account, most expensive first, from items of the
# usage report that carry the visibility of their repository.
export def repositories [items: list, hours: int]: nothing -> table {
    $items
    | where repositoryName? != null
    | group-by repositoryName
    | items {|name, group| {name: $name, visibility: $group.0.visibility, usage: (totals $group $hours)} }
    | sort-by --reverse {|row| $row.usage.cost }
    | each {|row| {repository: $row.name, visibility: $row.visibility} | merge (display $row.usage) }
}

# The plan of the account that owns a repository, or unknown when gh cannot see it.
def account-plan [owner: string, organization: bool]: nothing -> string {
    let path = if $organization { $'orgs/($owner)' } else { 'user' }
    let plan = (try { gh-call api $path --jq '.plan.name // ""' | str trim } catch { '' })
    if $plan == '' { 'unknown' } else { $plan }
}

# Show this month's GitHub Actions usage (minutes, artifact storage and cost) of the
# current repository, then of its owner's account repository by repository, and how
# much of the free usage included in the owner's plan is used. All private repositories
# of the account share it; standard runners are free in public repositories.
# Reading a personal account's billing requires the user scope of gh:
# gh auth refresh -h github.com -s user
export def main []: nothing -> record {
    if (which gh | is-empty) {
        error make {msg: 'GitHub CLI (gh) is not installed: https://cli.github.com'}
    }
    if (which git | is-empty) or (^git rev-parse --is-inside-work-tree | complete | get exit_code) != 0 {
        error make {msg: 'Not inside a Git repository'}
    }
    let repo = (try {
        gh-call repo view --json name,owner,visibility | from json
    } catch {|failure|
        error make {msg: $"Cannot find this repository on GitHub:\n($failure.msg)"}
    })
    let owner = $repo.owner.login
    let organization = ((gh-call api $'users/($owner)' --jq .type | str trim) == Organization)

    let now = (date now)
    let year = ($now | format date '%Y' | into int)
    let month = ($now | format date '%m' | into int)
    let account = if $organization { $'organizations/($owner)' } else { $'users/($owner)' }
    let items = (try {
        gh-call api $'($account)/settings/billing/usage?year=($year)&month=($month)'
        | from json
        | get usageItems
        | where {|item| ($item.product | str lowercase) == actions }
    } catch {|failure|
        let msg = if $organization {
            $"Only owners and billing managers of ($owner) can read its billing.\n($failure.msg)"
        } else if ($failure.msg | str contains '"user" scope') {
            $"Your gh login lacks the user scope, which GitHub requires to read the billing of a personal account. Add it with:\ngh auth refresh -h github.com -s user"
        } else {
            $"Only ($owner) can read their billing.\n($failure.msg)"
        }
        error make {msg: $msg}
    })
    let hours = (hours-in-month $year $month)
    # Deleted repositories keep their usage, which counts against the included usage.
    let visibilities = ($items
        | get -o repositoryName
        | compact
        | uniq
        | par-each {|name|
            let visibility = (try { gh-call api $'repos/($owner)/($name)' --jq .visibility | str trim } catch { 'deleted' })
            {name: $name, visibility: $visibility}
        }
        | reduce --fold {} {|row, all| $all | insert $row.name $row.visibility })
    let items = ($items | each {|item|
        $item | insert visibility ($visibilities | get -o ($item.repositoryName? | default '') | default unknown)
    })
    let visibility = ($repo.visibility | str lowercase)
    let usage = (totals ($items | where repositoryName? == $repo.name) $hours)
    let everything = (totals $items $hours)
    let private = ($items | where visibility != public)
    let shared = (totals $private $hours)
    let sharing = ($private | get -o repositoryName | compact | uniq | length)
    let plan = (account-plan $owner $organization)

    {
        repository: $'($owner)/($repo.name)'
        visibility: $visibility
        month: ($now | format date '%Y-%m')
        usage: (display $usage)
        account: ({name: $owner, type: (if $organization { 'organization' } else { 'personal account' }), plan: $plan}
            | merge (display $everything)
            | insert repositories (repositories $items $hours))
        'free usage': ({
            'shared by': (if $sharing == 1 { $'1 private repository of ($owner) used Actions this month' } else { $'($sharing) private repositories of ($owner) used Actions this month' })
            'this repository': (if $visibility == public { 'not counted: standard runners are free in public repositories' } else { 'counted' })
        } | merge (quota $plan $shared.compute $shared.storage))
    }
}
