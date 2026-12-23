package ru.practice.coinquest

import com.badlogic.gdx.graphics.Color
import com.badlogic.gdx.graphics.g2d.BitmapFont
import com.badlogic.gdx.scenes.scene2d.Stage
import com.badlogic.gdx.scenes.scene2d.ui.*
import com.badlogic.gdx.scenes.scene2d.utils.ChangeListener
import com.badlogic.gdx.scenes.scene2d.utils.Drawable
import com.badlogic.gdx.scenes.scene2d.utils.TextureRegionDrawable
import com.badlogic.gdx.scenes.scene2d.Actor
import com.badlogic.gdx.utils.Disposable

class Hud(private val stage: Stage, assets: Assets) : Disposable {
    private val skin = Skin()
    private val coins: Label
    private val health: ProgressBar
    private val overlay = Table()
    private val title: Label
    private val continueButton: TextButton
    private var lastState: GameState? = null
    var onPause = {}
    var onRestart = {}
    var onExit = {}

    init {
        val font = BitmapFont()
        skin.add("default-font", font)
        skin.add("white", TextureRegionDrawable(assets.region("spark")), Drawable::class.java)
        val panel = skin.newDrawable("white", Color.valueOf("14243dea"))
        val normal = skin.newDrawable("white", Color.valueOf("245778"))
        val hover = skin.newDrawable("white", Color.valueOf("327d91"))
        val down = skin.newDrawable("white", Color.valueOf("16384d"))
        val fill = skin.newDrawable("white", Color.valueOf("62d99b"))
        fill.minWidth = 0f
        fill.minHeight = 12f
        skin.add("default", Label.LabelStyle(font, Color.valueOf("edf2ff")))
        skin.add("default", TextButton.TextButtonStyle(normal, down, hover, font).apply { over = hover })
        skin.add("default-horizontal", ProgressBar.ProgressBarStyle(down, null).apply { knobBefore = fill })

        val root = Table()
        root.setFillParent(true)
        root.top().pad(14f)
        val hud = Table().apply { background = panel; pad(12f) }
        hud.add(Label("HP", skin)).padRight(8f)
        health = ProgressBar(0f, Rules.HEALTH.toFloat(), 1f, false, skin)
        hud.add(health).width(138f).height(18f)
        coins = Label("Coins", skin)
        hud.add(coins).padLeft(24f)
        root.add(hud).left().expandX()
        val pause = TextButton("Pause [Esc]", skin)
        listen(pause) { onPause() }
        root.add(pause).width(115f).height(42f).right()
        root.row()
        root.add(Label("A/D or arrows   |   SPACE: jump   |   Reach every gold coin", skin)).colspan(2).left().padTop(9f)
        stage.addActor(root)

        overlay.setFillParent(true)
        overlay.isVisible = false
        val card = Table().apply { background = panel; pad(30f) }
        title = Label("", skin)
        title.setFontScale(1.7f)
        card.add(title).padBottom(18f)
        card.row()
        continueButton = TextButton("Continue", skin)
        listen(continueButton) { onPause() }
        card.add(continueButton).width(220f).height(42f).pad(5f)
        card.row()
        val restart = TextButton("Restart", skin)
        listen(restart) { onRestart() }
        card.add(restart).width(220f).height(42f).pad(5f)
        card.row()
        val exit = TextButton("Exit", skin)
        listen(exit) { onExit() }
        card.add(exit).width(220f).height(42f).pad(5f)
        overlay.add(card)
        stage.addActor(overlay)
    }

    private fun listen(button: TextButton, action: () -> Unit) {
        button.addListener(object : ChangeListener() {
            override fun changed(event: ChangeEvent, actor: Actor) = action()
        })
    }

    fun updateStats(stats: RunStats) {
        health.value = stats.health.toFloat()
        coins.setText("Coins: ${stats.coins}/${stats.total}")
    }

    fun show(state: GameState) {
        if (state == lastState) return
        lastState = state
        overlay.isVisible = state != GameState.Playing
        continueButton.isVisible = state == GameState.Paused
        title.setText(when (state) {
            GameState.Playing -> ""
            GameState.Paused -> "Paused"
            GameState.Won -> "Cavern cleared!"
            GameState.Lost -> "Out of health"
        })
    }

    override fun dispose() = skin.dispose()
}
