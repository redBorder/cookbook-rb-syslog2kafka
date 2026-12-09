# Cookbook:: rb-syslog2kafka
# Resource:: config

actions :add, :remove
default_action :add

attribute :config_dir, kind_of: String, default: '/etc/redborder-syslog2kafka'
# vault sensor nodes (as node.run_state['sensors_info_all']['vault-sensor']): their syslog goes to rb_vault
attribute :vault_nodes, kind_of: Array, default: []
# addresses the listeners bind to (node ip and, on managers, the virtual ip). Never 0.0.0.0 nor 127.0.0.1:
# rsyslog keeps 127.0.0.1:514/udp for the local alarms, inventory and cep events
attribute :bind_ips, kind_of: Array, default: []
# memory assigned to the service in KB (node['redborder']['memory_services'])
attribute :memory, kind_of: Integer
