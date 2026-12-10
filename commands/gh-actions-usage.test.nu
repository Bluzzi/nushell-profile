use std/assert
use std/testing *
use ../tests/helpers.nu [fake-command make-repo]
use gh-actions-usage.nu [main dollars hours-in-month quota repositories totals]

def failure [] {
    try { gh-actions-usage; 'no error' } catch {|error| $error.msg }
}

# Items as the billing usage report gives them, one per day, SKU and repository.
def item [repository: string, sku: string, unit: string, quantity: float, gross: float, net: float] {
    {product: actions, sku: $sku, unitType: $unit, quantity: $quantity, grossAmount: $gross, netAmount: $net, repositoryName: $repository}
}

@test
def gh-actions-usage-requires-gh [] {
    assert ((with-env {PATH: []} { failure }) starts-with 'GitHub CLI (gh) is not installed')
}

@test
def gh-actions-usage-requires-a-repository [] {
    fake-command gh 'exit 1' 'exit /b 1'
    assert equal (failure) 'Not inside a Git repository'
}

@test
def gh-actions-usage-requires-a-github-repository [] {
    make-repo repo
    cd repo
    fake-command gh 'echo "no GitHub remote" >&2; exit 1' "echo no GitHub remote 1>&2\r\nexit /b 1"
    assert equal (failure) "Cannot find this repository on GitHub:\nno GitHub remote"
}

@test
def gh-actions-usage-counts-minutes-storage-and-cost [] {
    let items = [
        (item app 'Actions Linux' Minutes 400.0 2.4 0.0)
        (item app 'Actions macOS' Minutes 10.4 0.62 0.12)
        (item app 'Actions storage' GigabyteHours 372.0 0.125 0.0)
        (item app 'Actions cache storage' GigabyteHours 100.0 0.01 0.0)
    ]
    let result = (totals $items 744)
    assert equal $result.minutes 410
    assert equal ($result.compute | math round --precision 2) 3.02
    assert equal $result.storage 0.5
    assert equal ($result.cost | math round --precision 3) 3.155
    assert equal ($result.billed | math round --precision 2) 0.12
    assert equal (totals [] 744) {minutes: 0, compute: 0.0, storage: 0.0, cost: 0.0, billed: 0.0}
}

@test
def gh-actions-usage-counts-the-hours-of-a-month [] {
    assert equal (hours-in-month 2026 12) 744
    assert equal (hours-in-month 2028 2) 696
    assert equal (hours-in-month 2026 4) 720
}

@test
def gh-actions-usage-formats-dollars [] {
    assert equal (dollars 2.645) '$2.65'
    assert equal (dollars 12) '$12.00'
    assert equal (dollars 0.004) '$0.00'
}

@test
def gh-actions-usage-compares-usage-with-the-plan [] {
    let within = (quota free 2.65 0.25)
    assert equal $within.compute '$2.65 of $12.00 22%'
    assert equal $within.storage '0.25 GB of 0.50 GB 50%'
    assert equal $within.exceeded false
    assert equal (quota free 1.0 0.5).exceeded true
    assert equal (quota pro 18.0 0.1).exceeded true
    assert equal (quota team 17.0 1.9).exceeded false
    assert equal (quota business 1.0 0.1) {compute: '$1.00', storage: '0.10 GB', exceeded: 'unknown for the business plan'}
}

@test
def gh-actions-usage-lists-repositories-by-cost [] {
    let items = [
        (item site 'Actions Linux' Minutes 10.0 0.06 0.0 | insert visibility public)
        (item app 'Actions Linux' Minutes 100.0 0.6 0.0 | insert visibility private)
        (item app 'Actions storage' GigabyteHours 744.0 0.25 0.0 | insert visibility private)
        (item site 'Actions Linux' Minutes 5.0 0.03 0.0 | insert visibility public)
    ]
    let result = (repositories $items 744)
    assert equal ($result | select repository visibility minutes cost) [
        {repository: app, visibility: private, minutes: 100, cost: '$0.85'}
        {repository: site, visibility: public, minutes: 15, cost: '$0.09'}
    ]
    assert equal $result.0.storage 1GB
}
