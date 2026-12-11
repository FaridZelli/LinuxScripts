#!/bin/bash

# Script by Farid Zellipour
# https://github.com/FaridZelli
# Last updated 2026-12-11 5:44 AM

# Drop-in configuration file paths for DNS-over-TLS
RESOLVED_DROPIN="/etc/systemd/resolved.conf.d/99-dns-over-tls-resolved.conf"
NM_DROPIN="/etc/NetworkManager/conf.d/99-dns-over-tls-nm.conf"

# Pre-defined DNS-over-TLS providers
DNS_PROVIDERS=(
  "AdGuard (Block Malware, Ads and Trackers)|DNS=94.140.14.14#dns.adguard-dns.com 94.140.15.15#dns.adguard-dns.com 2a10:50c0::ad1:ff#dns.adguard-dns.com 2a10:50c0::ad2:ff#dns.adguard-dns.com"
  "AdGuard (No Threat Blocking)|DNS=94.140.14.140#unfiltered.adguard-dns.com 94.140.14.141#unfiltered.adguard-dns.com 2a10:50c0::1:ff#unfiltered.adguard-dns.com 2a10:50c0::2:ff#unfiltered.adguard-dns.com"
  "Cloudflare (Block Malware)|DNS=1.1.1.2#security.cloudflare-dns.com 1.0.0.2#security.cloudflare-dns.com 2606:4700:4700::1112#security.cloudflare-dns.com 2606:4700:4700::1002#security.cloudflare-dns.com"
  "Cloudflare (No Threat Blocking)|DNS=1.1.1.1#one.one.one.one 1.0.0.1#one.one.one.one 2606:4700:4700::1111#one.one.one.one 2606:4700:4700::1001#one.one.one.one"
  "DNS4EU (Block Malware, Ads and Trackers)|DNS=86.54.11.13#noads.joindns4.eu 86.54.11.213#noads.joindns4.eu 2a13:1001::86:54:11:13#noads.joindns4.eu 2a13:1001::86:54:11:213#noads.joindns4.eu"
  "DNS4EU (Block Malware)|DNS=86.54.11.1#protective.joindns4.eu 86.54.11.201#protective.joindns4.eu 2a13:1001::86:54:11:1#protective.joindns4.eu 2a13:1001::86:54:11:201#protective.joindns4.eu"
  "DNS4EU (No Threat Blocking)|DNS=86.54.11.100#unfiltered.joindns4.eu 86.54.11.200#unfiltered.joindns4.eu 2a13:1001::86:54:11:100#unfiltered.joindns4.eu 2a13:1001::86:54:11:200#unfiltered.joindns4.eu"
  "Quad9 (Block Malware)|DNS=9.9.9.9#dns.quad9.net 149.112.112.112#dns.quad9.net 2620:fe::fe#dns.quad9.net 2620:fe::9#dns.quad9.net"
  "Quad9 (No Threat Blocking)|DNS=9.9.9.10#dns10.quad9.net 149.112.112.10#dns10.quad9.net 2620:fe::10#dns10.quad9.net 2620:fe::fe:10#dns10.quad9.net"
)

# Check the current user
USER=$(whoami)
if [ "$USER" == "root" ]; then
  # Welcome text
  echo -e "
--------------------------------------------------
\033[32mYou are logged in as root.\033[0m
--------------------------------------------------"
else
  # Non-root user detected
  echo -e "
--------------------------------------------------
\033[31mWARNING: You do not seem to be logged in as root!\033[0m
--------------------------------------------------"
fi

# Ask whether to proceed
echo -e "
https://github.com/FaridZelli/LinuxScripts

This script will reconfigure your \033[36mFedora Workstation\033[0m environment.

Please ensure your system is already up-to-date.

By typing Y and pressing Enter, you agree that the author
bears no liability for any loss, damage or data corruption,
whether direct, indirect, incidental, consequential or punitive,
that may result from its use.

Continued use assumes your acceptance of these terms.

\033[33mDo you wish to continue? (Y/N)\033[0m
"
# User input
read -p "Your choice:" ANSWER
# Read input
case $ANSWER in
  Y|y )
    # Proceed with the rest of the script
    ;;
  * )
    # Stop the script for any other input
    echo "Stopping the script..."
    exit 1
    ;;
esac

# Ask whether to setup system-wide DNS-over-TLS
echo -e "
\033[33mWould you like to configure DNS-over-TLS on your system?\033[0m

1) Yes, configure my system to use DNS-over-TLS
2) No, skip this step
0) Exit
"
# User input
read -r -p "Your choice:" ANSWER
# Read input
CONFIGURE_DOT="no"
case "$ANSWER" in
  1 )
    # Check whether either drop-in configuration file already exists
    if [ -e "$RESOLVED_DROPIN" ] || [ -e "$NM_DROPIN" ]; then
      echo -e "
\033[31mExisting DNS-over-TLS drop-in configuration files were detected:\033[0m"
      if [ -e "$RESOLVED_DROPIN" ]; then
        echo "$RESOLVED_DROPIN"
      fi
      if [ -e "$NM_DROPIN" ]; then
        echo "$NM_DROPIN"
      fi
      echo -e "
\033[33mWould you like to overwrite existing drop-in files?\033[0m

1) Yes, overwrite all existing drop-in files
2) No, skip DNS-over-TLS configuration
0) Exit
"
      # User input
      read -r -p "Your choice:" OVERWRITE_ANSWER
      # Read input
      case "$OVERWRITE_ANSWER" in
        1 )
          CONFIGURE_DOT="yes"
          ;;
        2 )
          # Proceed with the rest of the script
          echo "Skipping..."
          ;;
        0 )
          # Exit the script
          echo "Stopping the script..."
          exit 1
          ;;
        * )
          # Stop the script for any other input
          echo "Invalid input, stopping the script..."
          exit 1
          ;;
      esac
    else
      CONFIGURE_DOT="yes"
    fi
    ;;
  2 )
    # Proceed with the rest of the script
    echo "Skipping..."
    ;;
  0 )
    # Exit the script
    echo "Stopping the script..."
    exit 1
    ;;
  * )
    # Stop the script for any other input
    echo "Invalid input, stopping the script..."
    exit 1
    ;;
esac

# Select a DNS-over-TLS provider and apply drop-in configuration files
if [ "$CONFIGURE_DOT" == "yes" ]; then
  PROVIDER_COUNT=${#DNS_PROVIDERS[@]}

  echo -e "
\033[33mSelect your preferred DNS-over-TLS provider.\033[0m

See https://www.privacyguides.org/en/dns/ for privacy implications.
"
  for i in "${!DNS_PROVIDERS[@]}"; do
    PROVIDER_NAME="${DNS_PROVIDERS[$i]%%|*}"
    echo "$((i + 1))) $PROVIDER_NAME"
  done
  echo "0) Exit"
  echo ""

  # User input
  read -r -p "Your choice:" PROVIDER_ANSWER
  # Read input
  if [ "$PROVIDER_ANSWER" == "0" ]; then
    # Exit the script
    echo "Stopping the script..."
    exit 1
  elif [[ "$PROVIDER_ANSWER" =~ ^[0-9]+$ ]] && [ "$PROVIDER_ANSWER" -ge 1 ] && [ "$PROVIDER_ANSWER" -le "$PROVIDER_COUNT" ]; then
    SELECTED_ENTRY="${DNS_PROVIDERS[$((PROVIDER_ANSWER - 1))]}"
    SELECTED_PROVIDER_NAME="${SELECTED_ENTRY%%|*}"
    SELECTED_DNS_LINE="${SELECTED_ENTRY#*|}"

    echo ""

    # Create drop-in directories if they do not exist
    if ! mkdir -p /etc/systemd/resolved.conf.d /etc/NetworkManager/conf.d; then
      echo -e "\033[31mERROR: Failed to create drop-in configuration directories.\033[0m"
      exit 1
    fi

    # Write systemd-resolved drop-in configuration (see resolved.conf(5))
    if ! printf '%s\n' \
      "# System-wide DNS-over-TLS drop-in configuration for systemd-resolved.service(8)" \
      "# Provider: $SELECTED_PROVIDER_NAME" \
      "# See resolved.conf(5) for option details." \
      "[Resolve]" \
      "$SELECTED_DNS_LINE" \
      "FallbackDNS=" \
      "Domains=~." \
      "DNSSEC=yes" \
      "DNSOverTLS=yes" \
      > "$RESOLVED_DROPIN"; then
      echo -e "\033[31mERROR: Failed to write $RESOLVED_DROPIN.\033[0m"
      exit 1
    fi

    # Write NetworkManager drop-in configuration (see NetworkManager.conf(5))
    if ! printf '%s\n' \
      "# Drop-in configuration for NetworkManager(8)" \
      "# Prevents NetworkManager from modifying /etc/resolv.conf or sending" \
      "# connection DNS configuration to systemd-resolved.service(8)." \
      "# See NetworkManager.conf(5) for option details." \
      "[main]" \
      "dns=none" \
      "systemd-resolved=false" \
      > "$NM_DROPIN"; then
      echo -e "\033[31mERROR: Failed to write $NM_DROPIN.\033[0m"
      exit 1
    fi

    # Restart services and flush local DNS resource record caches
    echo "Restarting NetworkManager.service and systemd-resolved.service..."
    if ! systemctl restart NetworkManager.service systemd-resolved.service; then
      echo -e "\033[31mERROR: Failed to restart NetworkManager.service or systemd-resolved.service.\033[0m"
      exit 1
    fi

    echo "Flushing local DNS resource record caches..."
    if ! resolvectl flush-caches; then
      echo -e "
\033[31mWARNING: Failed to flush systemd-resolved caches.\033[0m"
    fi

    echo -e "
\033[32mDNS-over-TLS has been configured.\033[0m"
  else
    # Stop the script for any other input
    echo "Invalid input, stopping the script..."
    exit 1
  fi
fi

# Ask whether to evaluate DNS-over-TLS and DNSSEC
if [ "$CONFIGURE_DOT" == "yes" ]; then
  echo -e "
\033[33mWould you like to evaluate DNS-over-TLS and DNSSEC availability?\033[0m

1) Yes, evaluate DNS-over-TLS and DNSSEC by querying duckduckgo.com
2) No, skip this step
0) Exit
"
  # User input
  read -r -p "Your choice:" ANSWER
  # Read input
  case "$ANSWER" in
1 )
      # Wait briefly for NetworkManager to restore connectivity after restart
      if command -v nm-online >/dev/null 2>&1; then
        nm-online -q -t 15
      fi

      echo -e "
Current systemd-resolved status:
"
      resolvectl status

      echo -e "
Resolving duckduckgo.com without using the local cache:
"
      if resolvectl query --cache=no duckduckgo.com; then
        echo -e "
\033[32mResolution succeeded.\033[0m

Based on the provided info, confirm that:
'Protocols' reports '+DNSSEC' and 'DNSSEC=yes/supported'
'Data was acquired via local or encrypted transport' reports 'yes'"
      else
        echo -e "
\033[31mWARNING: Lookup for duckduckgo.com failed. Verify network connectivity or inspect 'journalctl -u systemd-resolved'.\033[0m"
      fi

      echo ""
      read -r -p "Press Enter to proceed..."
      ;;
    2 )
      # Proceed with the rest of the script
      echo "Skipping..."
      ;;
    0 )
      # Exit the script
      echo "Stopping the script..."
      exit 1
      ;;
    * )
      # Stop the script for any other input
      echo "Invalid input, stopping the script..."
      exit 1
      ;;
  esac
fi

# Ask whether to install codecs
echo -e "
\033[33mWould you like to install non-free multimedia codecs from RPM Fusion? (Recommended)\033[0m

1) Yes, install non-free multimedia codecs
2) No, skip this step
0) Exit
"
# User input
read -p "Your choice:" ANSWER
# Read input
case $ANSWER in
  1 ) 
    # Adding RPM Fusion repository
    dnf install https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm
    dnf config-manager setopt fedora-cisco-openh264.enabled=1
    dnf config-manager setopt rpmfusion-free.enabled=1
    dnf config-manager setopt rpmfusion-free-updates.enabled=1
    dnf config-manager setopt rpmfusion-nonfree.enabled=1
    dnf config-manager setopt rpmfusion-nonfree-updates.enabled=1
    # Installing codecs
    dnf swap ffmpeg-free ffmpeg --allowerasing
    dnf install pipewire-codec-aptx libavcodec-freeworld gstreamer1-plugins-{base,good,good-extras,bad-freeworld,ugly} gstreamer1-plugin-{openh264,libav} --allowerasing
    dnf upgrade @multimedia --allowerasing
    ;;
  2 ) 
    # Proceed with the rest of the script
    echo "Skipping..."
    ;;
  0 ) 
    # Exit the script
    echo "Stopping the script..."
    exit 1
    ;;
  * )
    # Stop the script for any other input
    echo "Invalid input, stopping the script..."
    exit 1
    ;;
esac

# Ask whether to setup hardware acceleration
echo -e "
\033[33mWould you like to setup hardware video acceleration? (Recommended)\033[0m

1) Yes, install everything required by Intel and AMD GPUs
2) Only install Intel Media Driver and Intel Compute Runtime
3) Only install Mesa VA-API and Vulkan drivers from RPM Fusion
4) No, skip this step
0) Exit
"
# User input
read -p "Your choice:" ANSWER
# Read input
case $ANSWER in
  1 ) 
    # Installing drivers
    dnf install intel-media-driver intel-compute-runtime
    dnf install mesa-va-drivers-freeworld
    dnf swap mesa-vulkan-drivers mesa-vulkan-drivers-freeworld
    ;;
  2 ) 
    # Installing drivers
    dnf install intel-media-driver intel-compute-runtime
    ;;
  3 ) 
    # Installing drivers
    dnf install mesa-va-drivers-freeworld
    dnf swap mesa-vulkan-drivers mesa-vulkan-drivers-freeworld
    ;;
  4 ) 
    # Proceed with the rest of the script
    echo "Skipping..."
    ;;
  0 ) 
    # Exit the script
    echo "Stopping the script..."
    exit 1
    ;;
  * )
    # Stop the script for any other input
    echo "Invalid input, stopping the script..."
    exit 1
    ;;
esac

# Ask whether to setup Flathub
echo -e "
\033[33mWould you like to install Flatpak and setup Flathub?\033[0m

1) Yes, install Flatpak and only add Flathub
2) Yes, install Flatpak and add Flathub along with Flathub Beta
3) No, skip this step
0) Exit
"
# User input
read -p "Your choice:" ANSWER
# Read input
case $ANSWER in
  1 ) 
    # Installing Flatpak
    dnf install flatpak
    # Adding Flathub
    flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
    flatpak remote-modify --enable flathub
    ;;
  2 ) 
    # Installing Flatpak
    dnf install flatpak
    # Adding Flathub and Flathub Beta
    flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
    flatpak remote-add --if-not-exists flathub-beta https://dl.flathub.org/beta-repo/flathub-beta.flatpakrepo
    flatpak remote-modify --enable flathub
    flatpak remote-modify --enable flathub-beta
    ;;
  3 ) 
    # Proceed with the rest of the script
    echo "Skipping..."
    ;;
  0 ) 
    # Exit the script
    echo "Stopping the script..."
    exit 1
    ;;
  * )
    # Stop the script for any other input
    echo "Invalid input, stopping the script..."
    exit 1
    ;;
esac

# Ask whether to install post-upgrade maintenance packages
echo -e "
\033[33mWould you like to install post-upgrade maintenance packages?\033[0m

1) Yes, install remove-retired-packages and clean-rpm-gpg-pubkey
2) No, skip this step
0) Exit
"
# User input
read -p "Your choice:" ANSWER
# Read input
case $ANSWER in
  1 ) 
    # Installing remove-retired-packages and clean-rpm-gpg-pubkey
    dnf install remove-retired-packages clean-rpm-gpg-pubkey
    ;;
  2 ) 
    # Proceed with the rest of the script
    echo "Skipping..."
    ;;
  0 ) 
    # Exit the script
    echo "Stopping the script..."
    exit 1
    ;;
  * )
    # Stop the script for any other input
    echo "Invalid input, stopping the script..."
    exit 1
    ;;
esac

# End of script
echo -e "
--------------------------------------------------
\033[32mIt's time to reboot!\033[0m
--------------------------------------------------"
