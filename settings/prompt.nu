use git-prompt.nu

# Same layout as the PowerShell prompt: no right prompt, "> " after the status.
$env.PROMPT_COMMAND = {|| git-prompt }
$env.PROMPT_COMMAND_RIGHT = ''
$env.PROMPT_INDICATOR = ''
$env.PROMPT_MULTILINE_INDICATOR = '>> '
