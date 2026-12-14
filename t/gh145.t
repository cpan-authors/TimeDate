use strict;
use warnings;
use Test::More;
use Time::Zone;
use Date::Format qw(time2str strftime);
use POSIX ();

# GH#145: (1) an IANA-shaped zone the C library cannot load must not be
# accepted as UTC under its own name; (2) time2str/strftime must not
# upper-case an IANA name, which breaks the lookup on case-sensitive systems.

plan skip_all => "POSIX::tzset not implemented on $^O"
    unless eval { POSIX::tzset(); 1 };

my $t = 1700000000;    # Tue, 14 Nov 2023 22:13:20 UTC (CST in Chicago)

# (1) an unknown zone with a '/' is rejected
for my $zone ('Foo/Bar', 'Etc/Unknown', 'America/Nowhere') {
    is(tz_offset($zone, $t), undef, "tz_offset('$zone') is undef");
    is(tz2zone($zone, $t, 0), undef, "tz2zone('$zone') is undef");
    is(time2str("%T %Z %z", $t, $zone), "22:13:20 UTC +0000",
        "time2str labels unknown '$zone' as UTC");
}

# A zone given through $ENV{TZ} that the C library cannot load really is UTC
{
    local $ENV{TZ} = 'Foo/Bar';
    is(tz2zone(), 'UTC', "tz2zone() names an unloadable \$ENV{TZ} UTC");
}

# Valid IANA names need the zone data installed
my $has_tzdata = do {
    local $ENV{TZ} = 'America/Chicago';
    POSIX::tzset();
    (POSIX::tzname())[0] eq 'CST';
};
POSIX::tzset();

SKIP: {
    skip "IANA zone data not installed", 10 unless $has_tzdata;

    # UTC-like IANA names are still valid zones
    for my $zone ('Etc/UTC', 'Etc/GMT', 'Etc/Zulu', 'Africa/Abidjan') {
        is(tz_offset($zone, $t), 0, "tz_offset('$zone') is 0");
        ok(defined tz2zone($zone, $t, 0), "tz2zone('$zone') is defined");
    }

    # (2) IANA names keep their case
    is(time2str("%T %Z %z", $t, "America/Chicago"), "16:13:20 America/Chicago -0600",
        "time2str keeps the case of an IANA name");
    my @lt = localtime($t);
    is(strftime("%Z %z", @lt, "America/Chicago"), "America/Chicago -0600",
        "strftime keeps the case of an IANA name");
}

is(time2str("%T %Z", $t, "est"), "17:13:20 EST", "abbreviations are still upper-cased");

done_testing;
