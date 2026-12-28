# PlayToken Payments for Godot

Sell items inside your Godot game. Players pay in USDC from their own wallet, and you keep 93% of every sale. Your game keeps its own shop, art and inventory. [PlayToken](https://staging.playtoken.io) takes the payment and tells your game when to hand over the item.

> **PlayToken runs on test money today.** Test USDC has no cash value. Set `site` to `https://staging.playtoken.io` and use an empty test wallet.

## Install

Download `playtoken-payments-godot-0.1.0.zip` from [Releases](https://github.com/playtokenorg/playtoken-payments-godot/releases) and unzip it into your project folder. It adds `addons/playtoken_payments`. There is no plugin to turn on. Tested with Godot 4.7.

The addon has two parts. `PlayTokenClient` ships in the game. `PlayTokenServer` signs with your private key and refuses to start in a build for players. Export your server with the **Dedicated Server** mode.

## Do you need a game server?

| Your game | What it needs |
|---|---|
| Web build | No game server. Sell the payment items you set in [Studio](https://staging.playtoken.io/studio) |
| Web build with prices set per order | A game server |
| Downloaded game | A game server. It creates the order, and the game opens the payment page |

The server can be a Godot dedicated server or use another PlayToken SDK, such as Node. The [integration guide](https://staging.playtoken.io/integration.html) lists them all.

## Sell from a web build with no server

Register the game in [Studio](https://staging.playtoken.io/studio), add payment items and copy the game ID from Payments. Then:

```gdscript
var shop := PlayTokenClient.new("https://staging.playtoken.io", "your game ID")
var store := await shop.connect_wallet()
var purchase := await shop.buy("red-cape")
if purchase.get("status") == "granted":
	unlock(purchase.item)
```

`connect_wallet` asks for the player's wallet. `refresh` returns the prices, the odds and what the wallet owns. A failed call returns a dictionary with `error`.

## Connect a game server

Run this once. It creates the server's keys and waits for you to approve them in Studio.

```gdscript
var server := PlayTokenServer.new()
add_child(server)
var keys := PlayTokenServer.generate_keys()
var connection := await server.begin_connection(site, game, keys.public_key)
print("Open ", connection.url, " and match code ", connection.code)
var approval := await server.wait_for_approval(connection)
```

Save `keys.private_key` and `approval.verification_key` on the server. Never put the private key in a build that players download, and never commit it.

## Sell from a game server

Add the `PlayTokenServer` node to the scene tree before you call it.

```gdscript
var fault := server.start(site, game, private_key, verification_key)
var order := await server.create_checkout("sale-1", "4.99")
server.listen(func(delivery): return save_once(delivery))
```

Send `order.url` to the player's game, which opens the payment:

```gdscript
await shop.pay(url)
```

- `start` returns an empty string when the keys are fine. Problems while listening arrive in the `problem` signal.
- A delivery counts as saved when your function returns `true`. Save the item and the delivery ID together. The same delivery can arrive twice.
- Hand over the item only when `delivery.granted` is true and its reference and price match your saved order.
- For a random drop pass `{"outcomes": [...], "weights": [...]}` as the third value. The weights add up to 256, and players see the odds.

Moving to PlayToken's live site later changes only `site`, `game` and your keys. The addon stays the same.

## Help

The [changelog](CHANGELOG.md) lists every version. Report bugs in [Issues](https://github.com/playtokenorg/playtoken-payments-godot/issues) and security problems privately through [Security](https://github.com/playtokenorg/playtoken-payments-godot/security/advisories/new). Leave keys and unpaid payment links out of both.

This repository is published from PlayToken's own code with each release, so we can't merge pull requests here directly. When we take a change, it arrives with the next release.

An earlier PlayToken addon paid players coins for quests. That product ended in December 2026. It is unmaintained and does not work with this addon.

[MIT license](LICENSE.md). The Ed25519 code is ported from TweetNaCl, which is in the public domain.
