use std/assert
use std/testing *
use ../tests/helpers.nu fake-command
source ../settings/completions.nu

@test
def docker-completions-offer-the-candidates-of-docker [] {
    fake-command docker "printf 'compose\\tDefine applications\\ncommit\\tCreate an image\\n:4\\n'" "echo compose\tDefine applications\r\necho commit\tCreate an image\r\necho :4"
    assert equal ('docker com' | commandline complete | sort) [commit compose]
}

@test
def docker-completions-fall-back-to-files [] {
    touch notes.txt
    # No candidate while file names are allowed, an error, then a failing command.
    fake-command docker 'echo :0' 'echo :0'
    assert equal ('docker cp no' | commandline complete) [notes.txt]
    fake-command docker 'echo :1' 'echo :1'
    assert equal ('docker cp no' | commandline complete) [notes.txt]
    fake-command docker 'exit 1' 'exit /b 1'
    assert equal ('docker cp no' | commandline complete) [notes.txt]
    fake-command docker 'echo :4' 'echo :4'
    assert equal ('docker cp no' | commandline complete) []
}
