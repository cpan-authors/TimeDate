use strict;
use warnings;
use Test::More;
use Time::Zone;

# Where POSIX::tzset() is not implemented (MSWin32) it dies; an IANA zone name
# must then yield undef instead of killing the caller, and TZ must be restored.
{
    no warnings 'redefine';
    *Time::Zone::tzset = sub { die "POSIX::tzset not implemented on this architecture" };
}

my $had_tz = exists $ENV{TZ};
my $saved  = $ENV{TZ};

for my $zone ('America/Chicago', 'Etc/UTC', 'EST5EDT,M3.2.0/2,M11.1.0') {
    my $off = eval { tz_offset($zone) };
    is($@, '', "tz_offset('$zone') does not die without tzset");
    ok(!defined $off, "tz_offset('$zone') returns undef without tzset");

    my $name = eval { tz2zone($zone) };
    is($@, '', "tz2zone('$zone') does not die without tzset");
    ok(!defined $name, "tz2zone('$zone') returns undef without tzset");
}

is(exists $ENV{TZ}, $had_tz, "TZ presence restored");
is($ENV{TZ}, $saved, "TZ value restored");

is(tz_offset('EST'), -5 * 3600, "abbreviations do not need tzset");

done_testing;
