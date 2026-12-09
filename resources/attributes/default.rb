# x2kafka syslog listeners
default['redborder-syslog2kafka']['udp_port'] = 514
default['redborder-syslog2kafka']['tcp_port'] = 514
default['redborder-syslog2kafka']['kafka_brokers'] = ['kafka.service:9092']
default['redborder-syslog2kafka']['kafka_topic'] = 'rb_vault'
# keepalived checks /health on this port: keep it in sync with the health_port of redborder-syslog2kafka
# in cookbook-rb-manager and with the ports opened by cookbook-rb-firewall
default['redborder-syslog2kafka']['stats_port'] = 7985
