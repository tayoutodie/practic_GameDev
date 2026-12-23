package ru.practice.coinquest

// UI получает только небольшие снимки при изменении счёта или здоровья.
data class RunStats(val coins: Int, val total: Int, val health: Int)

sealed interface GameState {
    data object Playing : GameState
    data object Paused : GameState
    data object Won : GameState
    data object Lost : GameState
}

data class Platform(val x: Float, val y: Float, val width: Float, val height: Float)
data class CoinPosition(val x: Float, val y: Float)
data class Patrol(val left: Float, val right: Float, val y: Float)

object Rules {
    const val VIEW_WIDTH = 16f
    const val VIEW_HEIGHT = 9f
    const val LEVEL_WIDTH = 43f
    const val LEVEL_HEIGHT = 15f
    const val HEALTH = 3
    const val SPEED = 5f
    const val JUMP_SPEED = 10.1f
    const val STEP = 1f / 60f
    const val INVULNERABLE_SECONDS = 1.15f
}
