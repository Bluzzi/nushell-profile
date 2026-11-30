# Windows-style editing shortcuts. Ctrl+C keeps interrupting commands, and Ctrl+V
# stays with the terminal because this Nushell build lacks the system-clipboard feature.
$env.config.keybindings ++= ([
    [name modifier keycode event];
    [select_all control char_a { edit: SelectAll }]
    [undo control char_z { edit: Undo }]
    [redo control char_y { edit: Redo }]
    [delete_word_left control backspace { edit: BackspaceWord }]
    [delete_word_right control delete { edit: DeleteWord }]
    [select_left shift left { edit: MoveLeft, select: true }]
    [select_right shift right { edit: MoveRight, select: true }]
    [select_word_left control_shift left { edit: MoveWordLeft, select: true }]
    [select_word_right control_shift right { edit: MoveWordRight, select: true }]
    [select_to_line_start shift home { edit: MoveToLineStart, select: true }]
    [select_to_line_end shift end { edit: MoveToLineEnd, select: true }]
] | insert mode [emacs])

# Ctrl+R searches the history by fuzzy matching, instead of the default history menu.
$env.config.keybindings ++= [{
    name: fuzzy_history
    modifier: control
    keycode: char_r
    mode: [emacs]
    event: {
        send: executehostcommand
        # The command runs in the user's scope: the block keeps the import out of it.
        cmd: $"do { use ($nu.default-config-dir | path join modules history-search.nu | to nuon); history-search }"
    }
}]
