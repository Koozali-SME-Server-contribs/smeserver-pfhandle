%define name smeserver-pfhandle
Name: %{name}
%define version 11.0
%define release 6
Version: %{version}
Release: %{release}%{?dist}
BuildArch:     noarch
License:       GPL 
Group:         Networking/Info
Summary:       adds a panel for managing the PostAdd in po files queues using pfhandle
BuildRoot: /var/tmp/%{name}-%{version}-%{release}-buildroot
Source: %{name}-%{version}.tar.xz

Obsoletes:     qmHandle
Obsoletes:     e-smith-qmail-view
Obsoletes:     e-smith-qmHandle
Obsoletes:     smeserver-saco-qmHandle
Obsoletes:     smeserver-qmHandle
Provides:      smeserver-pfhandle
Requires:      smeserver-base
Requires:      smeserver-lib
Requires:      perl
Requires:      pfHandle >= 1.1-6
Requires:      smeserver-release >= 11

BuildRequires: smeserver-devtools
BuildRequires: gettext

AutoReqProv: no

%description
A panel for managing the PostAdd in po files queues using pfhandle
(http://launchpad.net/pfhandle)

%changelog
* Thu Nov 26 2026 Brian Read <brianr@koozali.org> 11.0-6.sme
- Add in po files [SME: 13867]

* Wed May 27 2026 Jean-Philippe Pialasse <jpp@koozali.org> 11.0-5.sme
- remove SM1 panel [SME: 13349]

* Thu Nov 13 2025 Vasarhelyi Zsolt <zsoltv@koozali.org> 11.0-3.sme
- Fix server-manager US locale [SME: 13274]

* Wed Nov 05 2025 Brian Read <brianr@koozali.org> 11.0-2.sme
- Refactor filenames, routes etc to bring it into line with other modules, v11 to reflect SME11 [SME: 13274]

* Mon Nov 03 2025 Vasarhelyi Zsolt <brianr@koozali.org> 1.0-1.sme
- Initial release [SME: 12853]

%prep
%setup
mkdir -p root/etc/e-smith/events/smeserver-pfhandle-update

%build
perl createlinks
# And compile the po files for easy interpretation by I18N in server manager
for potfile in root/usr/share/smanager/lib/SrvMngr/I18N/po/*/*.pot;
do
    #echo "potfile:"$potfile
    moddir=$(dirname "$potfile")
    module=$(basename "$potfile" .pot)
	moduleLC=$(echo "$module" | tr 'A-Z' 'a-z')
    #echo "moddir:"$moddir" module:"$module" moduleLC:"$moduleLC
    for pofile in $moddir/*.po; do
        [ -e "$pofile" ] || continue
        echo "pofile:"${pofile}
        lang=$(basename "$pofile" .po)
        #echo "lang:"$lang
        install -d "${moddir}/${lang}/LC_MESSAGES"
        #mkdir -p "${moddir}/${lang}/LC_MESSAGES"
        msgfmt --check -o "${moddir}/${lang}/LC_MESSAGES/${moduleLC}.mo" "$pofile"
        echo "module:"$(find "${moddir}/${lang}" -name '*.mo')
    done
done

%install
rm -rf $RPM_BUILD_ROOT

(cd root   ; find . -depth -print | cpio -dump $RPM_BUILD_ROOT)
rm -f e-smith-%{version}-filelist
/sbin/e-smith/genfilelist $RPM_BUILD_ROOT > %{name}-%{version}-filelist

%clean
rm -rf $RPM_BUILD_ROOT

%files -f %{name}-%{version}-filelist

%defattr(-,root,root)

%pre

%post -p /bin/sh

%preun

%postun -p /bin/sh
