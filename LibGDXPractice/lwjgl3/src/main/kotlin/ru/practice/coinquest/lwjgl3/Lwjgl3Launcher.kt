package ru.practice.coinquest.lwjgl3

import com.badlogic.gdx.backends.lwjgl3.Lwjgl3Application
import com.badlogic.gdx.backends.lwjgl3.Lwjgl3ApplicationConfiguration
import ru.practice.coinquest.CoinQuest

fun main(args: Array<String>) {
    val config = Lwjgl3ApplicationConfiguration().apply {
        setTitle("CoinQuest: Clockwork Caverns")
        setWindowedMode(960, 540)
        setResizable(true)
        useVsync(true)
        setForegroundFPS(60)
        if ("--smoke" in args || "--demo" in args) disableAudio(true)
    }
    Lwjgl3Application(CoinQuest("--smoke" in args, "--demo" in args), config)
}
