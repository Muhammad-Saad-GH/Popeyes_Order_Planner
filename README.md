# Popeyes Order Planner

A Flutter food ordering planner themed around Popeyes, built for SOFE 4640U Assignment 3.

## Features
- 24 Popeyes menu items seeded into a local SQLite database on first install
- Add, edit and delete food items
- Plan an order for a date within a daily target cost (selections that go over are blocked)
- Save order plans, search them by date, and list them newest first
- Edit and delete saved order plans

## Tech
Flutter, Dart, sqflite, intl

## Run
1. `flutter pub get`
2. Start an Android emulator
3. `flutter run`

Android only (sqflite does not support web or desktop).
