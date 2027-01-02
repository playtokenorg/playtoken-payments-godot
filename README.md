# PlayToken Payments for Godot

Sell items inside your Godot game. Players pay in USDC from their own wallet, and you keep 93% of every sale. Your game keeps its own shop, art and inventory. [PlayToken](https://staging.playtoken.io) takes the payment and tells your game when to hand over the item.

> **Staging uses Base Sepolia.** Set `site` to `https://staging.playtoken.io` and use a fresh wallet. USDC on this network has no cash value.

## Install

Download `playtoken-payments-godot-0.8.2.zip` from [Releases](https://github.com/playtokenorg/playtoken-payments-godot/releases) and unzip it into your project folder. It adds `addons/playtoken_payments`. There is no plugin to turn on. Tested with Godot 4.7.

The addon has two parts. `PlayTokenClient` ships in the game. `PlayTokenServer` signs with your server's secret and refuses to start in a build for players. Export your server with the **Dedicated Server** mode.

## Your game server

Every sale starts on your game server. It creates the order, so a player cannot change the price, and it hands over the item once PlayToken says the order is paid. The server can be a Godot dedicated server or use another PlayToken SDK, such as Node. The [guide](https://staging.playtoken.io/docs/) covers them all.

## Connect your server

Register the game in [Studio](https://staging.playtoken.io/studio) and copy its ID from Connection. Then run this once. It waits for you to approve the server in Studio.

```gdscript
func connect_game(site: String, game: String) -> void:
    var server := PlayTokenServer.new()
    add_child(server)
    var connection := await server.begin_connection(site, game)
    if connection.has("error"):
        push_error("Could not start the connection.")
        return
    print("Open ", connection.url, " and match code ", connection.code)
    var approval := await server.wait_for_approval(connection)
    if not approval.has("secret"):
        push_error("The server was not approved.")
        return
    if not store_private_config(site, game, approval.secret, approval.chain, approval.contract):
        push_error("Could not save the connection. Reconnect before selling.")
```

Implement `store_private_config` with your server's private storage outside the project. Never commit the secret or include it in a player export. Reconnecting replaces it.

## Sell an item

On the dedicated server, add one listener at startup. The database and player functions below belong to your game. Keep the same server node for every purchase.

```gdscript
var server := PlayTokenServer.new()

func start_shop(site: String, game: String, secret: String) -> bool:
    add_child(server)
    var fault := server.start(site, game, secret)
    if not fault.is_empty():
        push_error(fault)
        return false
    server.problem.connect(func(_message): push_warning("Delivery pending. Check the game server."))
    server.listen(save_once)
    return true

func buy_cape(purchase_id: String, player_id: String) -> void:
    var reference := Crypto.new().generate_random_bytes(16).hex_encode()
    var sale = await orders.find_or_create(purchase_id, player_id, reference, "Red cape", "4.99")
    if not sale or sale.recipient != player_id:
        return
    var order := await server.create_checkout(sale.reference, sale.price, {"name": sale.item})
    if order.has("error"):
        show_retry(purchase_id)
        return
    if not await orders.bind_checkout(sale.reference, order.id):
        show_retry(purchase_id)
        return
    if not order.get("url", "").is_empty():
        send_to_player(player_id, order.url)
    else:
        show_status(player_id, order.status)
```

Start selling only if `start_shop` returns `true`. Stop the listener with `server.stop()` when the server shuts down.

On the player's game, open the URL you received.

```gdscript
var shop := PlayTokenClient.new(site, game)
var result := await shop.pay(url)
```

A web build shows the payment inside the page. Save its web address under Game page in Studio first. A downloaded game opens the payment in the player's browser. When something fails, `result` has an `error`. In a web build `result.cancelled` is true when the player closed the payment, so show nothing then.

- `name` is the item's name and `player` is the player's name in your game. Both are optional, up to 40 letters. The payment then says "Pay $4.99 for Red cape", and a friend who gets the link sees who asked.
- `start` returns an empty string when the secret is fine. Problems while listening arrive in the `problem` signal.
- The player can press **Ask someone to pay** and send the link to someone else. The order then stays open for three days. `delivery.buyer` is the wallet that paid, so hand the item to the player you saved with the order.
- For a random drop add `"outcomes": [...]` and `"weights": [...]` to the third value. The weights add up to 256, and players see the odds.

### Save each delivery once

1. Make a new purchase ID on the server for each intentional purchase. Use the authenticated player ID. In one transaction, find the row by game and purchase ID or insert the proposed random reference, recipient, product, price, chain and contract. Always return the stored reference. Retry the same purchase ID after a timeout or restart.
2. Save the returned checkout ID before sending its URL. Allow the same ID on retry and refuse a different one. If the game stops before this write, repeat the original request with the stored reference.
3. In `save_once`, lock the purchase by game and reference. Check its order ID, chain, contract, price and any draw outcome. With a coupon, compare the saved list price to the delivery price even when the amount paid is lower. Leave unmatched events pending for reconciliation.
4. Insert `delivery.id` with a unique constraint on game and event ID. Only on a new insert, grant the saved recipient's item for `checkout.granted`, close a failed draw without a grant for `checkout.refunded`, or reverse the original grant for `refund`. A reversal has its own event ID.
5. Commit the event and inventory in the same transaction, then return `true`, including for an already committed event. Roll back a failed transaction. Return `false` on failure. All listeners must share this database.

Read `order.get("deliveryFailedAt")` after `await server.get_checkout(reference)` and an error check. The value is the Unix time in seconds. It appears when delivery is overdue and clears on acknowledgement or a settled refund. Check the saved purchase before asking for another payment.

Moving to PlayToken's live site later changes only `site`, `game` and your secret. The addon stays the same.

## Verify and update

For a [release download](https://github.com/playtokenorg/playtoken-payments-godot/releases), get `SHA256SUMS` from the same release and run `shasum -a 256 -c SHA256SUMS` in the download directory. Pin the version in your project. Use the latest release for fixes. Check the changelog and test a purchase and refund before updating.

## Help

The [changelog](CHANGELOG.md) lists every version. Report bugs in [Issues](https://github.com/playtokenorg/playtoken-payments-godot/issues) and security problems privately through [Security](https://github.com/playtokenorg/playtoken-payments-godot/security/advisories/new). Leave secrets and unpaid payment links out of both.

This repository is published from PlayToken's own code with each release, so we can't merge pull requests here directly. When we take a change, it arrives with the next release.

An earlier PlayToken addon paid players coins for quests. That product ended in December 2026. It is unmaintained and does not work with this addon.

[MIT license](LICENSE.md)
