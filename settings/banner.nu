# 'short' shows only the startup time; false hides the banner.
$env.config.show_banner = 'short'

# The built-in banner takes no custom text, so the hint is printed separately, above it.
if $nu.is-interactive {
    print $"Run (ansi green_bold)my-commands(ansi reset) to see the available commands."
}
