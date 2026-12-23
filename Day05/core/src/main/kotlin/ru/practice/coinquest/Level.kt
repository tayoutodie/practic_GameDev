package ru.practice.coinquest

import com.badlogic.gdx.graphics.Color
import com.badlogic.gdx.graphics.g2d.Animation
import com.badlogic.gdx.graphics.g2d.SpriteBatch
import com.badlogic.gdx.graphics.g2d.TextureRegion
import com.badlogic.gdx.math.MathUtils
import com.badlogic.gdx.math.Vector2
import com.badlogic.gdx.physics.box2d.*
import com.badlogic.gdx.utils.Array
import com.badlogic.gdx.utils.Disposable
import kotlin.math.abs
import kotlin.math.ceil

private enum class Tag { Ground, Wall, Player, Foot, Enemy, Coin }
private data class Collectible(val body: Body, val x: Float, val y: Float, var collected: Boolean = false)
private class Enemy(val body: Body, val patrol: Patrol, var movingRight: Boolean = true)

// Простой пул: частицы переиспользуются; при сборе монеты новых объектов нет.
private class Spark {
    var life = 0f
    var x = 0f
    var y = 0f
    var vx = 0f
    var vy = 0f
}
class Level(private val assets: Assets) : Disposable {
    private val world = World(Vector2(0f, -19f), true)
    private val floors = arrayOf(
        Platform(21.5f, .4f, 43f, .8f),
        Platform(6.7f, 2.4f, 3.2f, .5f),
        Platform(12f, 4.1f, 4f, .5f),
        Platform(18f, 5.9f, 4f, .5f),
        Platform(23.8f, 7.6f, 3.7f, .5f),
        Platform(29.5f, 9.3f, 4.4f, .5f),
        Platform(35.5f, 7.5f, 4.5f, .5f),
        Platform(39.8f, 5.5f, 3.5f, .5f)
    )
    private val positions = arrayOf(
        CoinPosition(4.5f, 1.35f), CoinPosition(6.7f, 3.1f),
        CoinPosition(12f, 4.8f), CoinPosition(18f, 6.6f),
        CoinPosition(23.8f, 8.3f), CoinPosition(29.5f, 10.0f),
        CoinPosition(35.5f, 8.2f), CoinPosition(39.8f, 6.2f)
    )
    private val coins = ArrayList<Collectible>()
    private val pendingCoins = ArrayList<Collectible>()
    private val touchingEnemies = HashSet<Body>()
    private val sparks = kotlin.Array(96) { Spark() }
    private val enemies = ArrayList<Enemy>()
    private val player = body(BodyDef.BodyType.DynamicBody, 2f, 1.5f)
    private var footContacts = 0
    private var jumpBuffer = 0f
    private var accumulator = 0f
    private var invulnerable = 0f
    private var animationTime = 0f
    private var coinTime = 0f
    private var facingRight = true
    private var health = Rules.HEALTH
    private var score = 0
    private val idle = animation(.25f, "hero_idle0", "hero_idle1")
    private val run = animation(.09f, "hero_run0", "hero_run1", "hero_run2", "hero_run3")
    private val jump = assets.region("hero_jump")
    private val enemyFrames = animation(.15f, "enemy0", "enemy1")
    private val tile = assets.region("tile")
    private val edge = assets.region("edge")
    private val crystal = assets.region("coin")
    private val lamp = assets.region("lamp")
    private val sparkRegion = assets.region("spark")
    val playerGrounded: Boolean get() = footContacts > 0 && abs(player.linearVelocity.y) < .3f
    val playerX: Float get() = player.position.x
    val playerY: Float get() = player.position.y
    val stats: RunStats get() = RunStats(score, positions.size, health)
    var state: GameState = GameState.Playing
        private set
    var onStatsChanged: ((RunStats) -> Unit)? = null

    init {
        player.isFixedRotation = true
        player.isBullet = true
        fixture(player, .36f, .48f, Tag.Player, density = 1f)
        fixture(player, .25f, .06f, Tag.Foot, sensor = true, offsetY = -.49f)
        floors.forEach { p -> fixture(body(BodyDef.BodyType.StaticBody, p.x, p.y), p.width / 2f, p.height / 2f, Tag.Ground) }
        fixture(body(BodyDef.BodyType.StaticBody, -.25f, 7f), .25f, 7f, Tag.Wall)
        fixture(body(BodyDef.BodyType.StaticBody, Rules.LEVEL_WIDTH + .25f, 7f), .25f, 7f, Tag.Wall)
        positions.forEach { p ->
            val b = body(BodyDef.BodyType.StaticBody, p.x, p.y)
            val shape = CircleShape().apply { radius = .32f }
            b.createFixture(FixtureDef().apply { this.shape = shape; isSensor = true }).userData = Tag.Coin
            shape.dispose()
            val c = Collectible(b, p.x, p.y)
            b.userData = c
            coins += c
        }
        arrayOf(Patrol(9f, 16f, 1.3f), Patrol(16.6f, 19.4f, 6.65f), Patrol(28.1f, 30.9f, 10.05f)).forEach { p ->
            val b = body(BodyDef.BodyType.KinematicBody, p.left, p.y)
            fixture(b, .44f, .45f, Tag.Enemy, sensor = true)
            enemies += Enemy(b, p)
        }
        world.setContactListener(object : ContactListener {
            override fun beginContact(c: Contact) {
                val a = c.fixtureA
                val b = c.fixtureB
                if (matches(a, b, Tag.Foot, Tag.Ground)) footContacts++
                if (matches(a, b, Tag.Player, Tag.Coin)) {
                    val coin = (if (a.userData == Tag.Coin) a.body.userData else b.body.userData) as? Collectible
                    if (coin != null && !coin.collected) {
                        coin.collected = true
                        pendingCoins += coin
                    }
                }
                if (matches(a, b, Tag.Player, Tag.Enemy)) touchingEnemies += if (a.userData == Tag.Enemy) a.body else b.body
            }
            override fun endContact(c: Contact) {
                val a = c.fixtureA
                val b = c.fixtureB
                if (matches(a, b, Tag.Foot, Tag.Ground)) footContacts = (footContacts - 1).coerceAtLeast(0)
                if (matches(a, b, Tag.Player, Tag.Enemy)) touchingEnemies -= if (a.userData == Tag.Enemy) a.body else b.body
            }
            override fun preSolve(c: Contact, old: Manifold) = Unit
            override fun postSolve(c: Contact, impulse: ContactImpulse) = Unit
        })
    }

    private fun animation(frameDuration: Float, vararg names: String): Animation<TextureRegion> {
        val frames = Array<TextureRegion>()
        names.forEach { frames.add(assets.region(it)) }
        return Animation(frameDuration, frames, Animation.PlayMode.LOOP)
    }

    private fun body(type: BodyDef.BodyType, x: Float, y: Float): Body =
        world.createBody(BodyDef().apply { this.type = type; position.set(x, y) })

    private fun fixture(body: Body, w: Float, h: Float, tag: Tag, density: Float = 0f, sensor: Boolean = false, offsetY: Float = 0f) {
        val shape = PolygonShape().apply { setAsBox(w, h, Vector2(0f, offsetY), 0f) }
        val f = body.createFixture(FixtureDef().apply {
            this.shape = shape
            this.density = density
            isSensor = sensor
            friction = 0f
        })
        f.userData = tag
        shape.dispose()
    }

    private fun matches(a: Fixture, b: Fixture, t1: Tag, t2: Tag): Boolean =
        (a.userData == t1 && b.userData == t2) || (a.userData == t2 && b.userData == t1)

    fun setPaused(paused: Boolean) {
        if (state == GameState.Playing && paused) state = GameState.Paused
        else if (state == GameState.Paused && !paused) state = GameState.Playing
        if (paused) { accumulator = 0f; jumpBuffer = 0f }
    }

    fun update(delta: Float, movement: Float, jumpPressed: Boolean) {
        if (state != GameState.Playing) return
        if (jumpPressed) jumpBuffer = .12f
        accumulator += delta.coerceIn(0f, .2f)
        while (accumulator >= Rules.STEP && state == GameState.Playing) {
            tick(movement)
            accumulator -= Rules.STEP
        }
        coinTime += delta
        animationTime += delta
    }

    private fun tick(movement: Float) {
        val dt = Rules.STEP
        invulnerable = (invulnerable - dt).coerceAtLeast(0f)
        val vy = player.linearVelocity.y
        player.setLinearVelocity(movement.coerceIn(-1f, 1f) * Rules.SPEED, vy)
        if (movement != 0f) facingRight = movement > 0
        if (jumpBuffer > 0f && footContacts > 0 && vy < 1f) {
            player.setLinearVelocity(player.linearVelocity.x, Rules.JUMP_SPEED)
            jumpBuffer = 0f
            assets.jumpSound?.play(.35f)
        }
        jumpBuffer = (jumpBuffer - dt).coerceAtLeast(0f)
        enemies.forEach { e ->
            if (e.body.position.x >= e.patrol.right) e.movingRight = false
            if (e.body.position.x <= e.patrol.left) e.movingRight = true
            e.body.setLinearVelocity(if (e.movingRight) 1.5f else -1.5f, 0f)
        }
        world.step(dt, 6, 2)
        // Мир Box2D не меняем в callback: обрабатываем монеты после step.
        if (pendingCoins.isNotEmpty()) {
            pendingCoins.forEach { c ->
                world.destroyBody(c.body)
                score++
                emitSparks(c.x, c.y)
                assets.collectSound?.play(.5f)
            }
            pendingCoins.clear()
            publish()
        }
        if (touchingEnemies.isNotEmpty() && invulnerable <= 0f) {
            health--
            invulnerable = Rules.INVULNERABLE_SECONDS
            assets.hurtSound?.play(.4f)
            publish()
        }
        if (playerY < -2f) {
            health = 0
            publish()
        }
        if (health <= 0) state = GameState.Lost
        else if (score == positions.size) state = GameState.Won
        sparks.forEach { p ->
            if (p.life > 0f) {
                p.life -= dt
                p.x += p.vx * dt
                p.y += p.vy * dt
                p.vy -= 6f * dt
            }
        }
    }

    private fun publish() { onStatsChanged?.invoke(stats) }

    private fun emitSparks(x: Float, y: Float) {
        var count = 0
        for (p in sparks) {
            if (p.life <= 0f) {
                p.x = x; p.y = y
                p.vx = MathUtils.random(-2f, 2f); p.vy = MathUtils.random(1f, 3f)
                p.life = .45f
                if (++count == 12) break
            }
        }
    }

    fun draw(batch: SpriteBatch) {
        floors.forEach { p ->
            val n = ceil(p.width).toInt()
            val tileW = p.width / n
            repeat(n) { i ->
                val x = p.x - p.width / 2f + i * tileW
                batch.draw(tile, x, p.y - p.height / 2f, tileW, p.height)
                batch.draw(edge, x, p.y + p.height / 2f - .12f, tileW, .13f)
            }
            if (p.y > 1f) batch.draw(lamp, p.x - .2f, p.y - .4f, .4f, .35f)
        }
        coins.forEach { c ->
            if (!c.collected) {
                val y = c.y + MathUtils.sin(coinTime * 4f + c.x) * .10f
                val w = .30f + .22f * abs(MathUtils.cos(coinTime * 3f + c.x))
                batch.draw(crystal, c.x - w / 2f, y - .27f, w, .54f)
            }
        }
        enemies.forEach { e ->
            val r = enemyFrames.getKeyFrame(animationTime)
            batch.draw(r, e.body.position.x - .5f, e.body.position.y - .5f, .99f, .99f)
        }
        if (invulnerable <= 0f || (invulnerable * 12f).toInt() % 2 == 0) {
            val region = if (footContacts == 0) jump else if (abs(player.linearVelocity.x) > .2f)
                run.getKeyFrame(animationTime) else idle.getKeyFrame(animationTime)
            if (facingRight) batch.draw(region, playerX - .55f, playerY - .51f, 1.1f, 1.1f)
            else batch.draw(region, playerX + .55f, playerY - .51f, -1.1f, 1.1f)
        }
        batch.setColor(1f, .82f, .18f, 1f)
        sparks.forEach { p -> if (p.life > 0f) batch.draw(sparkRegion, p.x, p.y, .12f, .12f) }
        batch.color = Color.WHITE
    }

    override fun dispose() = world.dispose()
}
