def pnpm-scripts [] {
    try {
        let scripts = (open package.json | get -o scripts)
        if ($scripts | describe) !~ '^record' { return [] }
        $scripts | transpose value description
        | update description {|row| if ($row.description | describe) == 'string' { $row.description } else { '' } }
    } catch { [] }
}

export extern 'pnpm run' [
    script?: string@pnpm-scripts
    ...args: string
]
