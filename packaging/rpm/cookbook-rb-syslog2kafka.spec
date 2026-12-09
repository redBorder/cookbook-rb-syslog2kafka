Name: cookbook-rb-syslog2kafka
Version: %{__version}
Release: %{__release}%{?dist}.1
BuildArch: noarch
Summary: cookbook to deploy redborder-syslog2kafka in redborder environments

License: AGPL 3.0
URL: https://github.com/redBorder/cookbook-rb-syslog2kafka
Source0: %{name}-%{version}.tar.gz


%description
%{summary}

%prep
%setup -qn %{name}-%{version}

%build

%install
mkdir -p %{buildroot}/var/chef/cookbooks/rb-syslog2kafka
cp -f -r  resources/* %{buildroot}/var/chef/cookbooks/rb-syslog2kafka
chmod -R 0755 %{buildroot}/var/chef/cookbooks/rb-syslog2kafka
install -D -m 0644 README.md %{buildroot}/var/chef/cookbooks/rb-syslog2kafka/README.md

%pre
if [ -d /var/chef/cookbooks/rb-syslog2kafka ]; then
    rm -rf /var/chef/cookbooks/rb-syslog2kafka
fi

%post
case "$1" in
  1)
    # This is an initial install.
    :
  ;;
  2)
    # This is an upgrade.
    if systemctl is-active --quiet opscode-erchef; then
      su - -s /bin/bash -c 'source /etc/profile && rvm gemset use default && env knife cookbook upload rb-syslog2kafka'
    fi
  ;;
esac

%postun
# Deletes directory when uninstall the package
if [ "$1" = 0 ] && [ -d /var/chef/cookbooks/rb-syslog2kafka ]; then
  rm -rf /var/chef/cookbooks/rb-syslog2kafka
fi

%files
%defattr(0644,root,root)
%attr(0755,root,root)
/var/chef/cookbooks/rb-syslog2kafka
%defattr(0644,root,root)
/var/chef/cookbooks/rb-syslog2kafka/README.md


%doc

%changelog
* Mon Dec 07 2026 Juan Soto <jsoto@redborder.com>
- first spec version
