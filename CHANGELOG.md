# Changelog

## 0.8.2

Handle connection and order errors in the example. Start one listener, save each purchase reference and commit inventory and delivery IDs together.

## 0.8.1

- One order that your game cannot save no longer slows down the orders after it. `listen` asks for the next order after half a second, and PlayToken offers the refused one again about 15 seconds later.
- You can run more than one game server for one game. PlayToken gives each order to one of them at a time.

## 0.8.0

- PlayToken sells no monthly passes for now, so `create_checkout` takes no `pass`. A delivery has no `pass`, `pass_paid` and `pass_until`. Fixed items and random drops work as before.
- One connection for one game. `start` takes no environment, and `select_test`, `select_live`, `select_simulation`, `prepare_simulation`, `authorize_live` and `editor_status` are gone. A delivery has no `environment`.

## 0.7.2

- Calling `listen` right after `stop` no longer leaves the old listener running next to the new one.

## 0.7.1

Clarify which network handles checkout and how the editor selection relates to staging.

## 0.7.0

Add signed editor selection and order authorization for the paired Base Sepolia profile in a local sandbox.

## 0.6.0

- Pair a single game once. Call `prepare_simulation` once on a local sandbox and use `select_simulation` to switch. Pass `"simulation"` to `start` for the simulation listener. Real payments remain locked.

## 0.5.0 (unreleased)

- Select a paired Test connection for one editor session with `select_test`. Read it back with `editor_status` and pass the confirmed selection to new orders. Deliveries include the game ID.

## 0.4.0

- The payment names the item. Give `create_checkout` a `name`, and players read "Pay $4.99 for Red cape". Without it they read "Pay $4.99 in" and the name of your game.
- Give it the `player` too, and a friend who is asked to pay sees who asked. Both are optional, up to 40 letters.
- `pay` answers with `cancelled` set to `true` in a web build when the player closes the payment, so your game can tell that from a problem. `error` is there as before.

## 0.3.0

- Every sale now comes from your game server. `connect_wallet`, `refresh`, `disconnect_wallet` and `buy` are gone, together with the payment items in Studio. A web build on an older version that calls them can no longer sell. Create the order with `create_checkout` on your server and open it with `pay`, which works as before.
- Give a player their money back from Sales in Studio, and your server hears about it. `listen` receives a delivery whose `type` is `refund`, after the sale itself was delivered. It has the sale's `reference` and `order` and its own `id`.
- PlayToken sends refunds only to servers on this version. `granted` is false for them. Check `type` and take the item back, or return `true` to leave it with the player.
- Players can ask someone else to pay with a link that works for three days. The item goes to the player who asked. Your game changes nothing.
- Sell a monthly pass. Give `create_checkout` a `pass`, the player signs once and PlayToken charges every 30 days, 12 times at most. `listen` receives a delivery whose `type` is `pass` after every payment and when the pass is over.
- A delivery has `type`, `refund_tx`, `pass`, `pass_paid` and `pass_until`.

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
