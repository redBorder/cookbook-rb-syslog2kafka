# Cookbook:: rb-syslog2kafka
# Provider:: config

include Syslog2kafka::Helper

action :add do
  begin
    config_dir = new_resource.config_dir
    vault_nodes = new_resource.vault_nodes
    bind_ips = new_resource.bind_ips
    memory = new_resource.memory

    # redborder-syslog2kafka ships the redborder-syslog2kafka unit running x2kafka
    dnf_package 'redborder-syslog2kafka' do
      action :upgrade
    end

    # restart redborder-syslog2kafka when a new x2kafka is installed
    dnf_package 'x2kafka' do
      action :upgrade
      notifies :restart, 'service[redborder-syslog2kafka]', :delayed unless node['redborder']['leader_configuring']
    end

    directory config_dir do
      owner 'root'
      group 'root'
      mode '0755'
    end

    # the config goes before the service so the first start already has it
    template "#{config_dir}/config.json" do
      source 'syslog2kafka_config.erb'
      cookbook 'rb-syslog2kafka'
      owner 'root'
      group 'root'
      mode '0644'
      retries 2
      variables(config: x2kafka_config(vault_nodes, bind_ips, memory))
      notifies :reload, 'service[redborder-syslog2kafka]', :delayed unless node['redborder']['leader_configuring']
    end

    service 'redborder-syslog2kafka' do
      supports status: true, start: true, restart: true, reload: true, stop: true
      if node['redborder']['leader_configuring']
        action [:enable, :stop]
      else
        action [:enable, :start]
      end
    end

    Chef::Log.info('rb-syslog2kafka cookbook has been processed')
  rescue => e
    Chef::Log.error(e.message)
  end
end

action :remove do
  begin
    service 'redborder-syslog2kafka' do
      supports stop: true, disable: true
      action [:stop, :disable]
    end

    Chef::Log.info('rb-syslog2kafka cookbook has been processed')
  rescue => e
    Chef::Log.error(e.message)
  end
end
