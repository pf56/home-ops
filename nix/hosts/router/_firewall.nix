{
  config,
  lib,
  pkgs,
  routerConfig,
  ...
}:

let
  inherit (routerConfig) interfaces vlans wellKnowns;
in
{
  networking = {
    nat.enable = false;
    firewall.enable = false;

    nftables = {
      enable = true;

      # doesn't work with flowtables
      checkRuleset = false;

      ruleset = ''
        table inet filter {
          define TALOS_WORKERS = {
            10.0.60.23,
            10.0.60.24,
            10.0.60.25
          }

          define TALOS_CONTROLPLANE = {
            10.0.60.20,
            10.0.60.21,
            10.0.60.22
          }

          define TALOS_NODES = {
           $TALOS_WORKERS,
           $TALOS_CONTROLPLANE
          }

          define NAMESERVERS = {
            ${wellKnowns.dns}
          }

          define MONITORING = {
            10.0.60.19
          }

          define INFISICAL = {
            10.0.60.4
          }

          define TS_QUAD100 = {
            100.100.100.100
          }

          flowtable f {
            hook ingress priority 0;
            devices = { ${interfaces.wan.name}, ${interfaces.lan1.name}, ${interfaces.lan2.name}, ${interfaces.lan3.name} }
            # flags offload
          }

          chain INPUT {
            type filter hook input priority filter; policy drop;

            # clamp mss
            tcp flags syn tcp option maxseg size set 1404

            # allow established/related, drop invalid
            ct state vmap { established : accept, related : accept, invalid : drop }

            # allow ICMP
            ip protocol icmp accept
            meta l4proto ipv6-icmp accept

            # Allow mDNS
            iifname { ${vlans.office.name}, ${vlans.iot.name}, ${vlans.server.name} } ip daddr 224.0.0.251 udp dport 5353 accept

            iif lo accept
            iifname ${interfaces.wan.name} jump WAN-LOCAL
            iifname ${interfaces.ppp.name} jump WAN-LOCAL
            iifname ${interfaces.dslite.name} jump WAN-LOCAL
            iifname ${interfaces.tailscale.name} jump TAILSCALE-LOCAL
            iifname ${vlans.mgmt.name} jump MGMT-LOCAL
            iifname ${vlans.office.name} jump OFFICE-LOCAL
            iifname ${vlans.iot.name} jump IOT-LOCAL
            iifname ${vlans.server.name} jump SERVER-LOCAL

            log prefix "nftables-input drop: " drop
          }

          chain FORWARD {
            type filter hook forward priority filter; policy drop;

            # clamp mss
            tcp flags syn tcp option maxseg size set 1404

            ip protocol { tcp, udp } ct state { established } flow offload @f

            # allow established/related, drop invalid
            ct state vmap { established : accept, related : accept, invalid : drop }

            # allow ICMP
            ip protocol icmp accept
            meta l4proto ipv6-icmp accept

            oifname ${interfaces.wan.name} jump ZONE_WAN
            oifname ${interfaces.ppp.name} jump ZONE_WAN
            oifname ${interfaces.dslite.name} jump ZONE_WAN
            oifname ${interfaces.tailscale.name} jump ZONE_TAILSCALE
            oifname ${vlans.mgmt.name} jump ZONE_MGMT
            oifname ${vlans.office.name} jump ZONE_OFFICE
            oifname ${vlans.iot.name} jump ZONE_IOT
            oifname ${vlans.server.name} jump ZONE_SERVER

            log prefix "nftables-forward drop: " drop
          }

          chain OUTPUT {
            type filter hook output priority filter; policy drop;

            # allow established/related, drop invalid
            ct state vmap { established : accept, related : accept, invalid : drop }

            # allow ICMP
            ip protocol icmp accept
            meta l4proto ipv6-icmp accept

            # Allow mDNS
            oifname { ${vlans.office.name}, ${vlans.iot.name}, ${vlans.server.name} } ip daddr 224.0.0.251 udp dport 5353 accept

            oif lo accept
            oifname ${interfaces.wan.name} accept
            oifname ${interfaces.ppp.name} accept
            oifname ${interfaces.dslite.name} accept
            oifname ${vlans.server.name} jump LOCAL-SERVER
            oifname ${interfaces.tailscale.name} jump LOCAL-TAILSCALE

            log prefix "nftables-output drop: " drop
          }

          chain ZONE_WAN {
            iifname ${vlans.mgmt.name} jump MGMT-WAN
            iifname ${vlans.office.name} jump OFFICE-WAN
            iifname ${vlans.iot.name} jump IOT-WAN
            iifname ${vlans.server.name} jump SERVER-WAN
            counter drop
          }

          chain ZONE_MGMT {
            iifname ${vlans.mgmt.name} accept comment "Loopback"
            iifname ${vlans.office.name} jump OFFICE-MGMT
            iifname ${vlans.server.name} jump SERVER-MGMT
            counter drop
          }

          chain ZONE_OFFICE {
            iifname ${vlans.office.name} accept comment "Loopback"
            counter drop
          }

          chain ZONE_IOT {
            iifname ${interfaces.tailscale.name} jump TAILSCALE-IOT
            iifname ${vlans.office.name} jump OFFICE-IOT
            iifname ${vlans.iot.name} accept comment "Loopback"
            counter drop
          }

          chain ZONE_SERVER {
            iifname ${interfaces.tailscale.name} jump TAILSCALE-SERVER
            iifname ${vlans.mgmt.name} jump MGMT-SERVER
            iifname ${vlans.office.name} jump OFFICE-SERVER
            iifname ${vlans.iot.name} jump IOT-SERVER
            iifname ${vlans.server.name} accept comment "Loopback"
            counter drop
          }

          chain ZONE_TAILSCALE {
            iifname ${vlans.office.name} jump OFFICE-TAILSCALE
            iifname ${interfaces.tailscale.name} accept comment "Loopback"
            counter drop
          }

          chain WAN-LOCAL {
            udp sport 547 udp dport 546 accept comment "Allow DHCPv6"
            counter drop
          }

          chain TAILSCALE-LOCAL {
            meta l4proto { tcp, udp } th dport 53 accept comment "Allow DNS"
            counter drop
          }

          chain TAILSCALE-SERVER {
            ip daddr $NAMESERVERS meta l4proto { tcp, udp } th dport 53 accept comment "Allow DNS"
            ip daddr 172.16.61.0/24 tcp dport { 80, 443 } accept comment "Allow Cilium LB"
            ip daddr 10.0.60.8 tcp dport { 443, 2222 } accept comment "Allow Forgejo"
            ip daddr $MONITORING tcp dport 3100 accept comment "Allow Alloy export"
            ip daddr $MONITORING tcp dport 9090 accept comment "Allow Prometheus export"
            counter drop
          }

          chain TAILSCALE-IOT {
            ip daddr 10.0.40.3 tcp dport { 443 } accept comment "Allow Home Assistant"
            counter drop
          }

          chain LOCAL-SERVER {
            ip daddr $NAMESERVERS meta l4proto { tcp, udp } th dport 53 accept comment "Allow DNS"
            ip daddr $NAMESERVERS tcp dport 179 accept comment "Allow BGP with DNS"
            ip daddr $TALOS_WORKERS tcp dport 179 accept comment "Allow BGP with Talos"
            ip daddr $MONITORING tcp dport 3100 accept comment "Allow Alloy export"
            ip daddr $MONITORING tcp dport 9090 accept comment "Allow Prometheus export"
            counter drop
          }

          chain LOCAL-TAILSCALE {
            ip daddr $TS_QUAD100 meta l4proto { tcp, udp } th dport 53 accept comment "Allow DNS"
            counter drop
          }

          chain OFFICE-WAN {
            accept
          }

          chain OFFICE-MGMT {
            ip daddr 10.0.10.2 tcp dport { 80, 443, 8006 } accept comment "Allow PVE"
            ip daddr 10.0.10.3 tcp dport { 80, 443 } accept comment "Allow MikroTik"
            counter drop
          }

          chain OFFICE-LOCAL {
            tcp dport 22 accept comment "Allow SSH"
            meta l4proto { tcp, udp } th dport 53 accept comment "Allow DNS"
            udp dport 67 udp sport 68 accept comment "Allow DHCP"
            udp dport 123 accept comment "Allow NTP"
          }

          chain OFFICE-SERVER {
            tcp dport 22 accept comment "Allow SSH"
            ip daddr 10.0.60.3 accept comment "Allow TrueNAS"
            ip daddr $MONITORING accept comment "Allow Monitoring"
            ip daddr $INFISICAL accept comment "Allow Infisical"
            ip daddr 10.0.60.8 tcp dport { 443, 2222 } accept comment "Allow Forgejo"

            ip daddr 10.0.60.5 tcp dport 6443 accept comment "Allow Kubernetes API"
            ip daddr $TALOS_NODES tcp dport 50000 accept comment "Allow Talos control plane"
            ip daddr 172.16.61.0/24 tcp dport { 80, 443 } accept comment "Allow Cilium LB"
          }

          chain OFFICE-IOT {
            ip daddr 10.0.40.3 tcp dport { 4357, 443 } accept comment "Allow Home Assistant"
            ip daddr 10.0.40.4 tcp dport { 8000, 8443, 8444, 8445, 8446 } accept comment "Allow Bosch SHC"
            ip daddr 10.0.40.8 tcp dport { 80, 443 } accept comment "Allow SLZB-06p10"
          }

          chain OFFICE-TAILSCALE {
            tcp dport 22 accept comment "Allow SSH"
          }

          chain MGMT-WAN {
            accept
          }

          chain MGMT-LOCAL {
            tcp dport 22 accept comment "Allow SSH"
            meta l4proto { tcp, udp } th dport 53 accept comment "Allow DNS"
            udp dport 67 udp sport 68 accept comment "Allow DHCP"
            udp dport 123 accept comment "Allow NTP"
          }

          chain MGMT-SERVER {
            ip daddr 172.16.61.3 meta l4proto { tcp, udp } accept comment "Allow Omada"
          }

          chain SERVER-WAN {
            accept
          }

          chain SERVER-LOCAL {
            tcp dport 22 accept comment "Allow SSH"
            meta l4proto { tcp, udp } th dport 53 accept comment "Allow DNS"
            udp dport 67 udp sport 68 accept comment "Allow DHCP"
            udp dport 123 accept comment "Allow NTP"
            tcp dport 179 accept comment "Allow BGP"
            tcp dport 9547 ip saddr $MONITORING accept comment "Allow Prometheus Kea exporter"
          }

          chain SERVER-MGMT {
            ip daddr 10.0.10.2 tcp dport { 80, 443 } accept comment "Allow TrueNAS API"
          }

          chain IOT-LOCAL {
            meta l4proto { tcp, udp } th dport 53 accept comment "Allow DNS"
            udp dport 67 udp sport 68 accept comment "Allow DHCP"
            udp dport 123 accept comment "Allow NTP"
          }

          chain IOT-WAN {
            tcp dport 853 meter iot_dns_tcp_log { ip saddr timeout 1m limit rate 5/minute burst 10 packets } log prefix "nftables-iot encrypted-dns drop: "
            tcp dport 853 counter drop comment "Deny DNS-over-TLS"
            udp dport { 784, 853, 8853 } meter iot_dns_udp_log { ip saddr timeout 1m limit rate 5/minute burst 10 packets } log prefix "nftables-iot encrypted-dns drop: "
            udp dport { 784, 853, 8853 } counter drop comment "Deny encrypted DNS over UDP"

            ip saddr 10.0.40.3 accept comment "Allow Home Assistant"
            ip saddr 10.0.40.4 accept comment "Allow Bosch Smart Home Controller"
            ip saddr 10.0.40.5 accept comment "Allow Zenfone 8"
            ip saddr 10.0.40.7 accept comment "Allow Roomba"
            ip saddr 10.0.40.8 accept comment "Allow SLZB"
            drop comment "Drop everything else"
          }

          chain IOT-SERVER {
            ip daddr 172.16.61.0/24 tcp dport { 80, 443 } accept comment "Allow Cilium LB"
          }
        }

        table ip nat {
          chain PREROUTING {
            type nat hook prerouting priority dstnat; policy accept;
            iifname ${vlans.iot.name} ip saddr 10.0.40.0/24 ip saddr != 10.0.40.3 udp dport 53 counter redirect to 53 comment "Redirect IoT UDP DNS"
            iifname ${vlans.iot.name} ip saddr 10.0.40.0/24 ip saddr != 10.0.40.3 tcp dport 53 counter redirect to 53 comment "Redirect IoT TCP DNS"
          }

          chain POSTROUTING {
            type nat hook postrouting priority 100; policy accept;
            oifname ${interfaces.wan.name} masquerade
          }
        }
      '';
    };
  };
}
