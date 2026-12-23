package ru.practice.coinquest

import com.badlogic.gdx.assets.AssetManager
import com.badlogic.gdx.audio.Music
import com.badlogic.gdx.audio.Sound
import com.badlogic.gdx.graphics.g2d.TextureAtlas
import com.badlogic.gdx.graphics.g2d.TextureRegion
import com.badlogic.gdx.utils.Disposable

class Assets : Disposable {
    private val manager = AssetManager()
    lateinit var atlas: TextureAtlas
        private set
    var collectSound: Sound? = null
        private set
    var jumpSound: Sound? = null
        private set
    var hurtSound: Sound? = null
        private set
    var music: Music? = null
        private set

    fun load(audioEnabled: Boolean) {
        manager.load("images/game.atlas", TextureAtlas::class.java)
        if (audioEnabled) {
            manager.load("audio/coin.wav", Sound::class.java)
            manager.load("audio/jump.wav", Sound::class.java)
            manager.load("audio/hurt.wav", Sound::class.java)
            manager.load("audio/cavern.wav", Music::class.java)
        }
        manager.finishLoading()
        atlas = manager.get("images/game.atlas", TextureAtlas::class.java)
        if (audioEnabled) {
            collectSound = manager.get("audio/coin.wav", Sound::class.java)
            jumpSound = manager.get("audio/jump.wav", Sound::class.java)
            hurtSound = manager.get("audio/hurt.wav", Sound::class.java)
            music = manager.get("audio/cavern.wav", Music::class.java)
        }
    }

    fun region(name: String): TextureRegion =
        atlas.findRegion(name) ?: error("В атласе отсутствует спрайт: $name")

    override fun dispose() = manager.dispose()
}
