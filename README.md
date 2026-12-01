# GiftListKit

Swift domain model for the gift list app.

- `WishList`, `Item`, `Subscription`, `Purchase` value types (Codable, Sendable).
- `GiftListService` (actor) enforces the rules, intended for the server side:
  - The creator sees every item and never sees purchase state.
  - Subscribers see only unpurchased items.
  - Only subscribers can buy, each item once; the owner can't subscribe to or buy from their own list.

```sh
swift test
```
