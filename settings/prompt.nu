# Path, Git status, then " ❯ ".
# A Ctrl+C that lands while the prompt is drawn (on Windows it reaches every process in
# the console, Nushell included) interrupts it: show the bare path instead of an error.
$env.PROMPT_COMMAND = {|| try { use ../modules/git-prompt.nu; git-prompt } catch { $env.PWD } }
$env.PROMPT_COMMAND_RIGHT = ''
$env.PROMPT_INDICATOR = $"(ansi light_gray) ❯ (ansi reset)"
$env.PROMPT_MULTILINE_INDICATOR = '>> '
