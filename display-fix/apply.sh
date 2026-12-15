#!/bin/zsh
# Install the display add-on (smooth panning + no tearing) into a Wine engine.
# Usage: zsh display-fix/apply.sh ENGINE/wswine.bundle
# Copies gr2display.dylib next to winemac.so and adds one "load this library"
# entry to winemac.so (then re-signs it). Safe to run again. Prints "changed"
# if it changed anything. Undo: zsh display-fix/apply.sh BUNDLE --remove
set -euo pipefail
HERE="${0:A:h}"
U="${1:?usage: apply.sh ENGINE/wswine.bundle [--remove]}/lib/wine/x86_64-unix"
MAC="$U/winemac.so"; LIB="@loader_path/gr2display.dylib"
[[ -f "$MAC" ]] || { echo "apply.sh: $MAC not found" >&2; exit 1; }
has_load() { otool -L "$MAC" | grep -q "$LIB"; }
changed=0

if [[ "${2:-}" == "--remove" ]]; then
  if [[ -f "$MAC.before-gr2display" ]]; then mv -f "$MAC.before-gr2display" "$MAC"; changed=1; fi
  [[ -f "$U/gr2display.dylib" ]] && { rm -f "$U/gr2display.dylib"; changed=1; }
  (( changed )) && echo changed; exit 0
fi

if ! cmp -s "$HERE/gr2display.dylib" "$U/gr2display.dylib" 2>/dev/null; then
  cp "$HERE/gr2display.dylib" "$U/gr2display.dylib"; changed=1
fi

if ! has_load; then
  [[ -f "$MAC.before-gr2display" ]] || cp "$MAC" "$MAC.before-gr2display"
  codesign --remove-signature "$MAC"
  # Append an LC_LOAD_DYLIB command in the header padding (perl ships with macOS).
  /usr/bin/perl -e '
    my ($f, $lib) = @ARGV; $lib .= "\0";
    open(my $fh, "+<:raw", $f) or die "open: $!"; local $/; my $d = <$fh>;
    my ($magic, $cpu, $sub, $ft, $ncmds, $sz) = unpack("V6", $d);
    die "not a 64-bit Mach-O\n" unless $magic == 0xfeedfacf;
    my $off = 32; my $min = length $d;
    for (1 .. $ncmds) {
      my ($cmd, $cs) = unpack("V2", substr($d, $off, 8));
      if ($cmd == 0x19) {
        my $n = unpack("V", substr($d, $off + 64, 4));
        for my $i (0 .. $n - 1) {
          my $so = unpack("V", substr($d, $off + 72 + $i * 80 + 48, 4));
          $min = $so if $so && $so < $min;
        }
      }
      $off += $cs;
    }
    my $size = (24 + length($lib) + 7) & ~7;
    die "no room in header\n" if $off + $size > $min || substr($d, $off, $size) =~ /[^\0]/;
    my $lc = pack("V6", 0xc, $size, 24, 2, 0x10000, 0) . $lib;
    $lc .= "\0" x ($size - length $lc);
    substr($d, $off, $size) = $lc;
    substr($d, 16, 8) = pack("V2", $ncmds + 1, $sz + $size);
    seek($fh, 0, 0); print $fh $d; close $fh;
  ' "$MAC" "$LIB"
  codesign -s - -f "$MAC" 2>/dev/null
  has_load || { mv -f "$MAC.before-gr2display" "$MAC"; echo "apply.sh: patch failed, restored original" >&2; exit 1; }
  changed=1
fi
(( changed )) && echo changed
exit 0
