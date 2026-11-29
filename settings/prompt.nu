# Same layout as the PowerShell prompt: path, Git status, then " > ".
$env.PROMPT_COMMAND = {|| use ../modules/git-prompt.nu; git-prompt }
$env.PROMPT_COMMAND_RIGHT = ''
$env.PROMPT_INDICATOR = $"(ansi light_gray) > (ansi reset)"
$env.PROMPT_MULTILINE_INDICATOR = '>> '
