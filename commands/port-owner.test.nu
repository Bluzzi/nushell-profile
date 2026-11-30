use std/assert
use std/testing *
use port-owner.nu [main parse-lsof process-name]

@test
def port-owner-names-a-process-after-its-program-when-the-thread-hides-it [] {
    assert equal (process-name {name: MainThread, command: '/usr/local/bin/node server.js'}) node
    assert equal (process-name {name: nginx, command: 'nginx: master process'}) nginx
}

@test
def port-owner-reads-lsof-output [] {
    let output = "p12\nf3\nn127.0.0.1:3000\nf4\nn[::1]:3000\np34\nf5\nn*:3000\n"
    assert equal (parse-lsof $output) [
        {pid: 12, address: '127.0.0.1'}
        {pid: 12, address: '::1'}
        {pid: 34, address: '*'}
    ]
    assert equal (parse-lsof '') []
}

@test
def port-owner-finds-nothing-on-a-free-port [] {
    assert equal (port-owner (port)) []
}

# The only process the test stops is the server it starts itself.
@test
def port-owner-finds-and-stops-a-listening-process [] {
    let port = (port)
    'require("net").createServer().listen(Number(process.argv[2]), "127.0.0.1");
    setTimeout(() => process.exit(), 60000);' | save server.js
    job spawn { ^node server.js $port | complete }
    mut owners = []
    for _ in 1..100 {
        $owners = (port-owner $port)
        if ($owners | is-not-empty) { break }
        sleep 100ms
    }
    assert equal ($owners | length) 1
    assert ($owners.0.name =~ node)
    assert equal $owners.0.address '127.0.0.1'
    assert equal $owners.0.lan false

    port-owner $port --kill
    for _ in 1..100 {
        if (port-owner $port | is-empty) { break }
        sleep 100ms
    }
    assert equal (port-owner $port) []
}
