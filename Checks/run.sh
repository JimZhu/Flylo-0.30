#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
xcrun swift Checks/CheckChangelog.swift
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cp Flylo/BrandPack.json Flylo/AllianceMarks.json Flylo/World.json "$tmp/"
xcrun swiftc Flylo/{Memoir,PhoneLayout,Production,Editions,Story,SmartImport,CloudWidgets,SyncPlan,ClubDesign,CollectionData,Keepsake,Atlas,Identity,Archive,AirTime,RouteInfo,Globe,Ticket,Home,Styling,Connect,History,LogParser,Carriers,Insignia,Membership,LogoSource,Breakdown,Letter,Thumbnail}.swift Checks/Regression.swift -o "$tmp/check"
"$tmp/check"
