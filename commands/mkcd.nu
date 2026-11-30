# Create a directory, with its missing parents, and move into it.
export def --env main [directory: path] {
    mkdir $directory
    cd $directory
}
