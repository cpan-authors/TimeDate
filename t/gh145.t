use strict;
use warnings;
use Test::More;
use POSIX ();
use Time::Zone;
use Date::Format qw(time2str strftime);

# GH#145: (1) an unknown IANA-shaped zone must not pass for UTC, and
# (2) time2str/strftime must not upper-case an IANA zone name (Linux file
# names are case-sensitive, so "AMERICA/CHICAGO" is not found there).

my $t = 1700000000;    # 2023-11-14 22:13:20 UTC: northern standard time

# Skip when the C library cannot load IANA zones (no tzset on MSWin32, GH#149,
# or a host without zoneinfo data).
my $has_iana = eval {
    POSIX::tzset();
    my $off = Time::Zone::tz_offset('America/Chicago', $t);
    defined $off && $off == -6 * 3600;
};
plan skip_all => 'IANA time zones are not available on this host' unless $has_iana;

# (1) unknown zone
ok(!defined tz_offset('Foo/Bar', $t), 'tz_offset("Foo/Bar") is undef');
ok(!defined tz_offset('Nowhere/Atlantis', $t), 'tz_offset("Nowhere/Atlantis") is undef');
ok(!defined tz_offset(':Foo/Bar', $t), 'tz_offset(":Foo/Bar") is undef');
is(time2str('%Z %z', $t, 'Foo/Bar'), 'UTC +0000', 'time2str labels an unknown zone UTC');
is(time2str('%T', $t, 'Foo/Bar'), '22:13:20', 'time2str formats an unknown zone as UTC time');

# Real zones whose offset is 0 still resolve.
is(tz_offset('Etc/UTC', $t), 0, 'Etc/UTC is 0');
is(tz_offset('Europe/London', $t), 0, 'Europe/London (winter) is 0');
is(time2str('%Z %z', $t, 'Etc/UTC'), 'Etc/UTC +0000', 'time2str keeps Etc/UTC');

# POSIX TZ rule strings containing "/" are left to the C library.
is(tz_offset('GMT0BST,M3.5.0/1,M10.5.0', $t), 0, 'POSIX rule string with "/" still resolves');

# (2) IANA names keep their case
is(time2str('%T %z', $t, 'America/Chicago'), '16:13:20 -0600', 'America/Chicago is -0600 in November');
# A summer epoch shifts by the summer offset whatever the date the suite runs.
is(time2str('%T %z', 1690000000, 'America/Chicago'), '23:26:40 -0500', 'America/Chicago is -0500 in July');
is(time2str('%T %z', 1690000000, 'Europe/Paris'), '06:26:40 +0200', 'Europe/Paris is +0200 in July');
is(time2str('%Z', $t, 'America/Chicago'), 'America/Chicago', '%Z keeps the IANA name as given');
is(time2str('%T %z', $t, 'Europe/Paris'), '23:13:20 +0100', 'Europe/Paris is +0100 in November');
is(time2str('%T %z', $t, 'Asia/Kolkata'), '03:43:20 +0530', 'Asia/Kolkata is +0530');
my @lt = localtime $t;
is(strftime('%z', @lt, 'America/Chicago'), '-0600', 'strftime keeps the IANA name case');

# Abbreviations and POSIX rule strings are still upper-cased (existing behaviour).
is(time2str('%T %z', $t, 'est5edt,m3.2.0/2,m11.1.0'), '17:13:20 -0500',
   'a lowercase POSIX rule string with "/" is still upper-cased');
is(time2str('%Z %z', $t, 'est'), 'EST -0500', 'an abbreviation is still upper-cased');

done_testing;
