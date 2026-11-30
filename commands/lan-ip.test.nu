use std/assert
use std/testing *
use lan-ip.nu [main local-addresses]

def interface [name: string, ...addresses: string] {
    {name: $name, ip: ($addresses | each {|address|
        {address: $address, protocol: (if ($address | str contains ':') { 'ipv6' } else { 'ipv4' })}
    })}
}

@test
def lan-ip-keeps-private-ipv4-addresses-of-physical-interfaces [] {
    let interfaces = [
        (interface Wi-Fi 'fe80::1' '192.168.1.14')
        (interface Ethernet '10.0.0.5' '172.20.1.2')
        (interface Loopback '127.0.0.1')
        (interface Other '169.254.3.4' '172.32.0.1' '8.8.8.8')
        (interface 'vEthernet (WSL)' '172.28.0.1')
        (interface docker0 '172.17.0.1')
        (interface 'VMware Network Adapter VMnet8' '192.168.80.1')
    ]
    assert equal (local-addresses $interfaces) [
        {interface: Wi-Fi, ip: '192.168.1.14'}
        {interface: Ethernet, ip: '10.0.0.5'}
        {interface: Ethernet, ip: '172.20.1.2'}
    ]
}

@test
def lan-ip-adds-the-url-of-a-port [] {
    for row in (lan-ip 3000) { assert equal $row.url $"http://($row.ip):3000" }
}
