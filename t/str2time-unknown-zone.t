use strict;
use warnings;
use Test::More;
use POSIX ();
use Time::Zone ();
use Date::Parse qw(str2time strptime);
use Date::Language;

# A ZONE argument that does not resolve makes str2time return undef and
# strptime return an empty list, as an unknown zone inside the date string
# already does. A zone in the string still wins over the ZONE argument.

my $de   = Date::Language->new('German');
my $date = '2025-01-01 10:00';
my $utc  = 1735725600;    # 2025-01-01 10:00:00 UTC

my @bad = ('../../etc/passwd', '/etc/passwd', 'NOSUCHZONE', 'xyzq');

# 'Foo/Bar' is unknown only where the C library can load IANA zones
# (GH#145); elsewhere libc decides, so it is left out.
my $t = 1700000000;
my $has_iana = eval {
    POSIX::tzset();
    my $off = Time::Zone::tz_offset('America/Chicago', $t);
    defined $off && $off == -6 * 3600;
};
push @bad, 'Foo/Bar' if $has_iana;

for my $zone (@bad) {
    is(str2time($date, $zone), undef, "str2time with ZONE '$zone' is undef");
    is(scalar(my @r = strptime($date, $zone)), 0,
        "strptime with ZONE '$zone' is an empty list");
    is($de->str2time($date, $zone), undef,
        "Date::Language str2time with ZONE '$zone' is undef");
    is(scalar(my @l = $de->strptime($date, $zone)), 0,
        "Date::Language strptime with ZONE '$zone' is an empty list");
    is(str2time($date, $zone, $utc), undef,
        "str2time with ZONE '$zone' and EPOCH is undef");
}

# The zone in the date string is used, so the ZONE argument is never needed.
is(str2time("$date GMT", 'NOSUCHZONE'), $utc,
    'a zone in the string wins over an unknown ZONE argument');
is(str2time("$date +0100", 'NOSUCHZONE'), $utc - 3600,
    'a numeric zone in the string wins over an unknown ZONE argument');
is($de->str2time("$date GMT", 'NOSUCHZONE'), $utc,
    'Date::Language: a zone in the string wins over an unknown ZONE argument');

# Known zones and a false ZONE (local time) are unchanged.
is(str2time($date, 'GMT'),   $utc,        'ZONE GMT');
is(str2time($date, '+0200'), $utc - 7200, 'ZONE +0200');
is(str2time($date, 'EST'),   $utc + 18000, 'ZONE EST');
is($de->str2time($date, 'GMT'), $utc, 'Date::Language ZONE GMT');
# A false ZONE takes the local offset at the current time, so allow for DST.
for my $zone (undef, '') {
    my $got = str2time($date, $zone);
    ok(defined $got && abs($got - str2time($date)) <= 3600,
        'a false ZONE (' . (defined $zone ? "''" : 'undef') . ') is local time');
}

done_testing;
