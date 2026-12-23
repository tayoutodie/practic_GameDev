package ru.practice.coinquest

import com.badlogic.gdx.ApplicationAdapter
import com.badlogic.gdx.Gdx
import com.badlogic.gdx.Input
import com.badlogic.gdx.InputAdapter
import com.badlogic.gdx.InputMultiplexer
import com.badlogic.gdx.graphics.OrthographicCamera
import com.badlogic.gdx.graphics.Pixmap
import com.badlogic.gdx.graphics.PixmapIO
import com.badlogic.gdx.graphics.g2d.SpriteBatch
import com.badlogic.gdx.graphics.g2d.TextureRegion
import com.badlogic.gdx.math.MathUtils
import com.badlogic.gdx.physics.box2d.Box2D
import com.badlogic.gdx.scenes.scene2d.Stage
import com.badlogic.gdx.utils.ScreenUtils
import com.badlogic.gdx.utils.viewport.FitViewport
import kotlin.math.exp

class CoinQuest(private val smoke: Boolean = false, private val demo: Boolean = false) : ApplicationAdapter() {
    private lateinit var assets: Assets
    private lateinit var batch: SpriteBatch
    private lateinit var camera: OrthographicCamera
    private lateinit var viewport: FitViewport
    private lateinit var level: Level
    private lateinit var stage: Stage
    private lateinit var hud: Hud
    private lateinit var background: TextureRegion
    private var jumpRequested = false
    private var restartRequested = false
    private var smokeFrames = 0
    private var pilot = RoutePilot()
    private var demoFrames = 0
    private var demoResultLogged = false
    private var pausedAtX = 0f
    private var jumped = false

    override fun create() {
        Box2D.init()
        assets = Assets().apply { load(!smoke && !demo) }
        batch = SpriteBatch()
        camera = OrthographicCamera()
        viewport = FitViewport(Rules.VIEW_WIDTH, Rules.VIEW_HEIGHT, camera)
        background = assets.region("cave")
        stage = Stage(FitViewport(960f, 540f))
        hud = Hud(stage, assets).apply {
            onPause = { togglePause() }
            onRestart = { restartRequested = true }
            onExit = { Gdx.app.exit() }
        }
        newLevel()
        Gdx.input.inputProcessor = InputMultiplexer(stage, object : InputAdapter() {
            override fun keyDown(keycode: Int): Boolean = when (keycode) {
                Input.Keys.ESCAPE -> { togglePause(); true }
                Input.Keys.SPACE, Input.Keys.UP, Input.Keys.W -> {
                    if (level.state == GameState.Playing) jumpRequested = true
                    true
                }
                else -> false
            }
        })
        assets.music?.apply { isLooping = true; volume = .17f; play() }
    }

    private fun newLevel() {
        if (::level.isInitialized) level.dispose()
        level = Level(assets)
        level.onStatsChanged = hud::updateStats
        hud.updateStats(level.stats)
        hud.show(level.state)
        camera.position.set(Rules.VIEW_WIDTH / 2f, Rules.VIEW_HEIGHT / 2f, 0f)
        camera.update()
        jumpRequested = false
    }

    private fun togglePause() {
        level.setPaused(level.state == GameState.Playing)
        jumpRequested = false
        stage.keyboardFocus = null
        hud.show(level.state)
    }

    override fun render() {
        if (restartRequested) { restartRequested = false; newLevel() }
        val delta = if (smoke || demo) Rules.STEP else Gdx.graphics.deltaTime.coerceAtMost(.12f)
        val left = Gdx.input.isKeyPressed(Input.Keys.A) || Gdx.input.isKeyPressed(Input.Keys.LEFT)
        val right = Gdx.input.isKeyPressed(Input.Keys.D) || Gdx.input.isKeyPressed(Input.Keys.RIGHT)
        if (demo) pilot.update(level)
        val move = if (demo) pilot.move else if (smoke) 1f else (if (right) 1f else 0f) - (if (left) 1f else 0f)
        if (smoke && smokeFrames == 40) { pausedAtX = level.playerX; togglePause() }
        if (smoke && smokeFrames == 50) {
            check(kotlin.math.abs(pausedAtX - level.playerX) < .001f) { "Pause did not freeze physics" }
            togglePause()
        }
        level.update(delta, move, jumpRequested || (demo && pilot.jump) || (smoke && smokeFrames == 100))
        if (smoke && smokeFrames in 101..140 && level.playerY > 1.7f) jumped = true
        jumpRequested = false
        stage.keyboardFocus = null
        hud.show(level.state)
        val t = 1f - exp(-7f * delta)
        camera.position.x = MathUtils.lerp(camera.position.x, level.playerX, t)
            .coerceIn(Rules.VIEW_WIDTH / 2f, Rules.LEVEL_WIDTH - Rules.VIEW_WIDTH / 2f)
        camera.position.y = MathUtils.lerp(camera.position.y, level.playerY + 1.8f, t)
            .coerceIn(Rules.VIEW_HEIGHT / 2f, Rules.LEVEL_HEIGHT - Rules.VIEW_HEIGHT / 2f)
        camera.update()

        ScreenUtils.clear(.05f, .08f, .13f, 1f)
        viewport.apply()
        batch.projectionMatrix = camera.combined
        batch.begin()
        // Неподвижный дальний план, затем платформы и спрайты из того же атласа.
        batch.draw(background, camera.position.x - Rules.VIEW_WIDTH / 2f,
            camera.position.y - Rules.VIEW_HEIGHT / 2f, Rules.VIEW_WIDTH, Rules.VIEW_HEIGHT)
        level.draw(batch)
        batch.end()
        stage.viewport.apply()
        stage.act(delta)
        stage.draw()

        if (demo) {
            demoFrames++
            if (demoFrames % 120 == 0) Gdx.app.log("Demo", "x=${level.playerX}, y=${level.playerY}, stats=${level.stats}")
            if (level.state == GameState.Won && !demoResultLogged) {
                demoResultLogged = true
                Gdx.app.log("Demo", "All coins collected via keyboard-equivalent input. ${level.stats}")
                capture("victory.png")
            }
            if (level.state == GameState.Lost || demoFrames >= 1800) {
                check(level.state == GameState.Won) { "Demo did not finish: ${level.stats}" }
                Gdx.app.exit()
            }
        }
        if (smoke && smokeFrames == 36) capture("gameplay.png")
        if (smoke && smokeFrames == 44) capture("pause.png")
        if (smoke && ++smokeFrames >= 145) {
            check(level.playerX > 3f) { "Player did not move" }
            check(level.stats.coins >= 1) { "Coin sensor did not collect" }
            check(jumped) { "Jump did not move player upwards" }
            Gdx.app.log("Smoke", "movement, collection, pause and jump passed; draw calls=${batch.renderCalls}")
            Gdx.app.exit()
        }
    }

    private fun capture(name: String) {
        val folder = System.getProperty("coinquest.capture") ?: return
        val pixmap = Pixmap.createFromFrameBuffer(0, 0, Gdx.graphics.backBufferWidth, Gdx.graphics.backBufferHeight)
        try { PixmapIO.writePNG(Gdx.files.absolute("$folder/$name"), pixmap, -1, true) }
        finally { pixmap.dispose() }
    }

    override fun resize(width: Int, height: Int) {
        viewport.update(width, height)
        stage.viewport.update(width, height, true)
    }

    override fun pause() {
        if (::level.isInitialized && level.state == GameState.Playing) togglePause()
        assets.music?.pause()
    }

    override fun resume() { if (::assets.isInitialized) assets.music?.play() }

    override fun dispose() {
        level.dispose()
        stage.dispose()
        hud.dispose()
        batch.dispose()
        assets.dispose()
    }
}
