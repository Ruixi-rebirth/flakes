#!/usr/bin/env bash
set -eu

system_config=/etc/fonts/fonts.conf
system_include='<include ignore_missing="yes">/etc/fonts/conf.d</include>'

# Respect alternate Fontconfig configurations. This workaround targets the
# standard NixOS configuration and the generic-family rules it includes.
if [[ -n ${FONTCONFIG_FILE:-} || -n ${FONTCONFIG_PATH:-} || ! -r $system_config ]] ||
	[[ $(<"$system_config") != *"$system_include"* ]]; then
	exec "$@"
fi

config_dir=$(mktemp -d "${TMPDIR:-/tmp}/binance-fontconfig.XXXXXX")
trap 'rm -rf -- "$config_dir"' EXIT
mkdir "$config_dir/conf.d"

for rule in /etc/fonts/conf.d/*.conf; do
	[[ -e $rule ]] || continue
	# Skip rules using syntax unsupported by the bundled Fontconfig.
	case ${rule##*/} in
	48-guessfamily.conf | 48-spacing.conf | 49-sansserif.conf) continue ;;
	esac
	ln -s "$rule" "$config_dir/conf.d/"
done

sed "s|/etc/fonts/conf.d</include>|$config_dir/conf.d</include>|" \
	"$system_config" >"$config_dir/fonts.conf"
FONTCONFIG_FILE="$config_dir/fonts.conf" "$@"
