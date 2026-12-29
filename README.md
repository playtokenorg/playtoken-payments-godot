# PlayToken Payments for Godot

Sell items inside your Godot game. Players pay in USDC from their own wallet, and you keep 93% of every sale. Your game keeps its own shop, art and inventory. [PlayToken](https://staging.playtoken.io) takes the payment and tells your game when to hand over the item.

> **Staging uses Base Sepolia.** Set `site` to `https://staging.playtoken.io` and use a fresh wallet. USDC on this network has no cash value.

## Install

Download `playtoken-payments-godot-0.7.1.zip` from [Releases](https://github.com/playtokenorg/playtoken-payments-godot/releases) and unzip it into your project folder. It adds `addons/playtoken_payments`. There is no plugin to turn on. Tested with Godot 4.7.

The addon has two parts. `PlayTokenClient` ships in the game. `PlayTokenServer` signs with your server's secret and refuses to start in a build for players. Export your server with the **Dedicated Server** mode.

## Your game server

Every sale starts on your game server. It creates the order, so a player cannot change the price, and it hands over the item once PlayToken says the order is paid. The server can be a Godot dedicated server or use another PlayToken SDK, such as Node. The [guide](https://staging.playtoken.io/docs/) covers them all.

## Connect your server

Register the game in [Studio](https://staging.playtoken.io/studio) and copy its ID from Connection. Then run this once. It waits for you to approve the server in Studio.

```gdscript
var server := PlayTokenServer.new()
add_child(server)
var connection := await server.begin_connection(site, game)
print("Open ", connection.url, " and match code ", connection.code)
var approval := await server.wait_for_approval(connection)
```

Save `approval.secret` on the server. PlayToken never shows it again. Never put it in a build that players download, and never commit it. If you lose it, connect again.

## Switch payment environments

The Unity plugin routes new local editor orders to Anvil in **Test** and Base Sepolia in **Live**. Staging uses Base Sepolia. USDC on either network has no cash value. Mainnet is locked. The Unity editor handles setup and selection. Player builds and independent game servers keep their own connection.

For a game already paired with both networks, keep the two approved clients on your server. Use `select_live` with the paired Base Sepolia profile and current session on the local client. Before each new Live checkout call `authorize_live` with that selection. Check that the signed request succeeded and the returned site, game ID, chain 84532, store and token match the approval. Only then use the separate staging client with its own credential. If the selection is stale or the service is unavailable, stop. Never fall back to another network. The staging client returns `test` for its environment. Keep the chain ID with each order to identify its network.

Use a unique reference across the game. Record the environment, game, reference, recipient and terms before requesting checkout. Keep both listeners running with separate inventories. Recover the original order by reference on its original connection. Match every signed delivery to the saved order. Commit the event ID and inventory change together before acknowledging, including for refunds.


## Sell an item

Add the `PlayTokenServer` node to the scene tree before you call it.

```gdscript
var fault := server.start(site, game, secret)
var order := await server.create_checkout("sale-1", "4.99", {"name": "Red cape", "player": "Mia"})
server.listen(func(delivery): return save_once(delivery))
```

Send `order.url` to the player's game, which opens the payment:

```gdscript
var shop := PlayTokenClient.new(site, game)
var result := await shop.pay(url)
```

A web build shows the payment inside the page. Save its web address under Game page in Studio first. A downloaded game opens the payment in the player's browser. When something fails, `result` has an `error`. In a web build `result.cancelled` is true when the player closed the payment, so show nothing then.

- `name` is the item's name and `player` is the player's name in your game. Both are optional, up to 40 letters. The payment then says "Pay $4.99 for Red cape", and a friend who gets the link sees who asked.
- `start` returns an empty string when the secret is fine. Problems while listening arrive in the `problem` signal.
- A delivery counts as saved when your function returns `true`. Save the item and the delivery ID together. The same delivery can arrive twice.
- Hand over the item only when `delivery.granted` is true and its reference and price match your saved order.
- The player can press **Ask someone to pay** and send the link to someone else. The order then stays open for three days. `delivery.buyer` is the wallet that paid, so hand the item to the player you saved with the order.
- `delivery.type` is `refund` when you gave the player their money back in Studio. Take back the item of `delivery.order`.
- For a random drop add `"outcomes": [...]` and `"weights": [...]` to the third value. The weights add up to 256, and players see the odds.

### Sell a monthly pass

```gdscript
var order := await server.create_checkout("pass-1", "4.99", {"pass": "gold-pass", "name": "Gold pass"})
```

Call `listen` before you create the first pass. PlayToken charges the player every 30 days, 12 times at most. Your server gets a delivery whose `type` is `pass` after every payment and one more when the pass is over:

- `pass_paid` is true while the pass is paid and false when it is over. Save it with the player of your `reference`.
- `delivery["pass"]` is the pass ID, `pass_until` is the end of the paid days in Unix seconds and `order` stays the same for the whole pass. `granted` is false for these deliveries.
- A renewal can arrive a moment after `pass_until`, so take the pass away only when `pass_paid` is false.
- To sell the pass to the player again, create a new order with a new reference.

Moving to PlayToken's live site later changes only `site`, `game` and your secret. The addon stays the same.

## Help

The [changelog](CHANGELOG.md) lists every version. Report bugs in [Issues](https://github.com/playtokenorg/playtoken-payments-godot/issues) and security problems privately through [Security](https://github.com/playtokenorg/playtoken-payments-godot/security/advisories/new). Leave secrets and unpaid payment links out of both.

This repository is published from PlayToken's own code with each release, so we can't merge pull requests here directly. When we take a change, it arrives with the next release.

An earlier PlayToken addon paid players coins for quests. That product ended in December 2026. It is unmaintained and does not work with this addon.

[MIT license](LICENSE.md)
