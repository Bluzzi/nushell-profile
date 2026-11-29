let dotenv = ($env.FILE_PWD | path dirname | path join '.env')
if ($dotenv | path type) == 'file' {
    # Do not expose the parser's input in diagnostics.
    let variables = (try { open $dotenv } catch { null })
    if ($variables | describe) =~ '^record' {
        try { load-env $variables } catch {
            print --stderr 'Could not load the profile dotenv variables'
        }
    } else {
        print --stderr 'Could not parse the profile dotenv file'
    }
}
