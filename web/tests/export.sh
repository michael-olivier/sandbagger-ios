#!/bin/sh
# Run on a Mac after changing the app's scoring or sample data: rewrites fixtures.json from the Swift code.
set -e
cd "$(dirname "$0")/../.."
tool="$(mktemp -d)/export"
swiftc -swift-version 6 -parse-as-library -o "$tool" web/tests/ExportFixtures.swift Sandbagger/Features.swift \
  Sandbagger/Models/*.swift Sandbagger/Scoring/*.swift Sandbagger/Data/SampleData.swift Sandbagger/Data/LeagueStore.swift Sandbagger/Data/LeagueResults.swift Sandbagger/Data/TournamentDirecting.swift Sandbagger/Data/ScoreCorrections.swift \
  Sandbagger/Data/HandicapService.swift Sandbagger/Data/DemoProfile.swift Sandbagger/Data/PhoneAccounts.swift
"$tool" > web/tests/fixtures.json
