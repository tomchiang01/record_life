# Task Context: Add default categories and UI icon mapping

Session ID: 2026-03-08-category-seed
Created: 2026-03-08T00:00:00Z
Status: in_progress

## Current Request
Add default categories: Food, Beverages, Transportation, Shopping, Entertainment, Home, Electronics, Medical, Other, Salary (only Salary is income). Persist seeds and update UI to display an icon and color per category using a centralized mapping (no DB schema change).

## Context Files (Standards to Follow)
- .opencode/context/core/standards/code-quality.md
- .opencode/context/core/workflows/component-planning.md
- .opencode/context/core/workflows/task-delegation-basics.md

## Reference Files (Source Material)
- lib/db/app_db.dart
- lib/screens/transaction_detail_screen.dart
- lib/screens/transactions_screen.dart
- lib/screens/categories_screen.dart
- lib/providers.dart

## External Docs Fetched
None

## Components
- DB Seeding: add default category names into ensureInitialized() with name-checks
- UI Mapping: add lib/utils/category_meta.dart with name->icon+color mapping
- UI Rendering: show icons in Dropdown, Categories list, and Transactions list

## Constraints
- Do NOT alter DB schema. Use an in-memory mapping for icons/colors.
- Avoid duplicate category inserts by checking existing names.
- Follow code-quality.md standards: small functions, explicit dependencies, testable.

## Exit Criteria
- [ ] Default categories seeded safely without duplicates
- [ ] UI shows icon+label consistently in category dropdown and lists
- [ ] flutter analyze passes (no new errors)
- [ ] Unit tests still pass
