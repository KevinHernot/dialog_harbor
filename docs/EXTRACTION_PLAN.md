# Dialog Harbor Extraction Plan

## Goal

Extract Hopen's dialog reliability system into a reusable Flutter package with product-agnostic dialog events and orchestration primitives.

## First Migration Slice

- `hopen/lib/domain/core/events/dialog_event_dispatcher.dart`
- `hopen/lib/presentation/router/dialog_orchestrator.dart`

## Expected Refactors

- replace Hopen-specific dialog subclasses with generic event contracts
- decouple Riverpod and app-specific repositories from the core package
- split persistence interfaces from widget presentation helpers
- package navigation-safe orchestration separately from product UI widgets

## Nice Follow-Ups

- sample app demonstrating buffered startup delivery
- SQLite/shared-preferences persistence adapters
- guidance for incoming-call, approval-flow, and alert-style dialogs

