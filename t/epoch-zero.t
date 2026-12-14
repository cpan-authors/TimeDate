use strict;
use warnings;
use Test::More;
use POSIX ();
use Time::Zone;
use Date::Format qw(time2str);

# Epoch 0 (1970-01-01T00:00:00Z) is a real time, not "now". Britain kept
# British Standard Time (+0100) all year from 1968 to 1971, so both epoch 0
# and epoch 1 are +0100 in Europe/London whatever the date the suite runs.

# Skip when the C library cannot load IANA zones (no tzset on MSWin32, GH#149,
# or a host without zoneinfo data).
my $has_iana = eval {
    POSIX::tzset();
    my $off = Time::Zone::tz_offset('America/Chicago', 1700000000);
    defined $off && $off == -6 * 3600;
};

SKIP: {
    skip 'IANA time zones are not available on this host', 4 unless $has_iana;

    is(tz_offset('Europe/London', 0), 3600, 'tz_offset("Europe/London", 0) is the 1970 offset');
    is(tz_offset('Europe/London', 1), 3600, 'tz_offset("Europe/London", 1) is the 1970 offset');
    is(time2str('%T %z', 0, 'Europe/London'), '01:00:00 +0100', 'time2str at epoch 0 uses the 1970 offset');
    is(time2str('%T %z', 1, 'Europe/London'), '01:00:01 +0100', 'time2str at epoch 1 uses the 1970 offset');
}

# An abbreviation gives the same answer at epoch 0 and epoch 1.
is(tz_offset('EDT', 0), tz_offset('EDT', 1), 'tz_offset("EDT") agrees at epoch 0 and 1');
is(tz_offset('EST', 0), tz_offset('EST', 1), 'tz_offset("EST") agrees at epoch 0 and 1');

# The local offset and zone name at epoch 0 match epoch 1.
is(tz_local_offset(0), tz_local_offset(1), 'tz_local_offset agrees at epoch 0 and 1');

{
    local $ENV{TZ} = 'EST5EDT';
    POSIX::tzset();
    is(tz2zone(undef, 0), tz2zone(undef, 1), 'tz2zone agrees at epoch 0 and 1');
}
POSIX::tzset();

# An undefined or empty time still means "now".
ok(defined tz_offset('EDT', undef), 'tz_offset with an undefined time resolves');
{
    my @w;
    local $SIG{__WARN__} = sub { push @w, @_ };
    tz_offset('EST', '');
    tz_local_offset('');
    is_deeply(\@w, [], 'an empty time is "now" and raises no warning');
}

done_testing;
