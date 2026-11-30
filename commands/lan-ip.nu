# Interfaces of virtual machines, containers and VPNs, which devices on the network cannot reach.
const virtual = '(?i)^(vethernet|veth|docker|br-|virbr|vmnet|utun|tun|tap|wg)|vmware|virtualbox|tailscale'

# The private IPv4 addresses of the physical interfaces in a sys net table.
export def local-addresses [interfaces: table]: nothing -> table<interface: string, ip: string> {
    $interfaces
    | where name !~ $virtual
    | each {|interface|
        $interface.ip
        | where protocol == ipv4 and address =~ '^(10\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.)'
        | each {|ip| {interface: $interface.name, ip: $ip.address} }
    }
    | flatten
}

# Show the IP address other devices on the same network use to reach this computer.
# The app must listen on that address or on 0.0.0.0, and the firewall must allow it.
export def main [
    port?: int # Also show the URL of the app running on this port.
]: nothing -> table {
    let addresses = (local-addresses (sys net))
    if $port == null { return $addresses }
    $addresses | insert url {|row| $"http://($row.ip):($port)" }
}
