module Syslog2kafka
  module Helper
    DOMAIN_FIELDS = %w(sensor_uuid deployment deployment_uuid namespace namespace_uuid market market_uuid
                       organization organization_uuid service_provider service_provider_uuid campus
                       campus_uuid building building_uuid floor floor_uuid).freeze

    # x2kafka allows every sender when allowed_ips is empty, so without vault sensors
    # the listeners only accept this address, which never sends
    NO_SENDERS = ['255.255.255.255'].freeze

    # Builds the x2kafka config that replaces the remote syslog input of rsyslog
    # (rsyslog_99-parse_rfc5424.conf.erb of cookbook-rsyslog): the syslog of each vault
    # sensor goes to rb_vault with the same sensor fields, matched by the sender IP.
    # Senders that are not vault sensors are dropped, as rsyslog did not send them to kafka.
    # Each bind IP gets one UDP and one TCP listener: x2kafka binds one address per listener.
    # memory (KB) sizes the in-memory queue of x2kafka.
    def x2kafka_config(vault_nodes, bind_ips = [], memory = nil)
      enrichment_map = syslog_enrichment_map(vault_nodes)
      allowed_ips = enrichment_map.empty? ? NO_SENDERS : enrichment_map.keys

      listeners = []
      syslog_bind_ips(bind_ips).each do |ip|
        { 'udp' => node['redborder-syslog2kafka']['udp_port'], 'tcp' => node['redborder-syslog2kafka']['tcp_port'] }.each do |proto, port|
          listeners << {
            'name' => "redborder-syslog2kafka-#{proto}-#{ip}",
            'proto' => "syslog_#{proto}",
            'bind' => ip,
            'port' => port,
            'topic' => node['redborder-syslog2kafka']['kafka_topic'],
            'allowed_ips' => allowed_ips,
            'enrichment_key' => 'fromhost_ip',
            'enrichment_map' => enrichment_map,
          }
        end
      end

      config = {
        'brokers' => node['redborder-syslog2kafka']['kafka_brokers'].to_a,
        'topic' => node['redborder-syslog2kafka']['kafka_topic'],
        'client_id' => 'redborder-syslog2kafka',
        'async' => true,
        'stats_socket' => '/run/redborder-syslog2kafka/redborder-syslog2kafka.sock',
        # keepalived health checks /health on this port from the other managers
        'stats_bind' => '0.0.0.0',
        'stats_port' => node['redborder-syslog2kafka']['stats_port'],
        'listeners' => listeners,
      }
      # same sizing as the kafka queue of http2k; without memory (nil or 0) x2kafka keeps its default (50000)
      config['channel_buffer_size'] = [memory / 10, 1000].max if memory.to_i.positive?
      config
    end

    # One flat entry per sender IP with the fields rsyslog added to the events of the sensor.
    # rsyslog stopped at the first rule matching the IP, so the first sensor of an IP wins.
    def syslog_enrichment_map(vault_nodes)
      enrichment_map = {}
      vault_nodes.sort_by { |n| n.name.to_s }.each do |vault_node|
        rb = vault_node['redborder'] || {}
        ip = rb['ipaddress'].to_s
        next if ip.empty?

        if enrichment_map.key?(ip)
          Chef::Log.warn("redborder-syslog2kafka: sender #{ip} already mapped, ignoring #{vault_node.name}")
          next
        end

        enrichment = {
          'sensor_ip' => ip,
          'sensor_name' => vault_node['rbname'] || vault_node.name,
        }
        DOMAIN_FIELDS.each do |field|
          enrichment[field] = rb[field] unless rb[field].to_s.empty?
        end
        enrichment_map[ip] = enrichment
      end
      enrichment_map
    end

    # 0.0.0.0 would take 127.0.0.1:514 from rsyslog, which still receives the local events there
    def syslog_bind_ips(bind_ips)
      ips = bind_ips.map(&:to_s).reject { |ip| ip.empty? || ip == '0.0.0.0' || ip.start_with?('127.') }.uniq
      ips.empty? ? [node['ipaddress'].to_s] : ips
    end
  end
end
