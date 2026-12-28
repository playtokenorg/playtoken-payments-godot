# Changelog

## 0.2.0

Version 0.1.0 stops working with PlayToken. Update, then connect your game server once more.

- One secret replaces the private key, the public key and the verification key. PlayToken creates it when you approve the server, and your server saves that one value.
- `begin_connection` takes the site and the game ID, and `wait_for_approval` returns the `secret`. `generate_keys` is gone.
- Requests and deliveries are signed with HMAC-SHA256 from the engine.
- Linking a player to one wallet is gone, with `begin_link`, `complete_link` and the `player` value. Your saved order says who gets the item.

## 0.1.0

First public release.

- A web build sells Studio payment items without a game server.
- A downloaded game opens an order's payment page in the player's browser.
- A game server creates orders, receives signed deliveries and reads settlements.
