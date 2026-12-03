-- Limits can be overwritten in another addon.
COMMENTATOR_MAX_OFFENSIVE_SPELLS = COMMENTATOR_MAX_OFFENSIVE_SPELLS or 5;
COMMENTATOR_MAX_DEFENSIVE_SPELLS = COMMENTATOR_MAX_DEFENSIVE_SPELLS or 5;
COMMENTATOR_MAX_DEBUFF_SPELLS = COMMENTATOR_MAX_DEBUFF_SPELLS or 2;

COMMENTATOR_INVERSE_SCALE = 768/1080;

TOURNAMENTARENA_ZONESTATE_SCANNING = "scanning"; -- Waiting to join a match
TOURNAMENTARENA_ZONESTATE_TRANSFERRING_IN = "transferring_in"; -- Joining a match
TOURNAMENTARENA_ZONESTATE_TRANSFERRING_OUT = "transferring_out"; -- Leaving a match
TOURNAMENTARENA_ZONESTATE_PREMATCH = "prematch"; -- In a match that hasn't started
TOURNAMENTARENA_ZONESTATE_OBSERVING = "observing"; -- In a match that has started
TOURNAMENTARENA_ZONESTATE_SCOREBOARD = "scoreboard"; -- Match is over, at the scoreboard
TOURNAMENTARENA_ZONESTATE_RESETTING = "resetting"; -- A reset was requested, determining the appropriate state to be in
