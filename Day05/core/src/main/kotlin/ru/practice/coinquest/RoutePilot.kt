package ru.practice.coinquest

import kotlin.math.abs

// Тестовый маршрут использует только движение и прыжки, без изменения координат,
// количества монет и HP. Его можно включить через --demo для повторяемого QA.
class RoutePilot {
    private data class Hop(val launchX: Float, val landX: Float, val landY: Float)
    private val hops = arrayOf(
        Hop(4.10f, 6.7f, 3.13f),
        Hop(7.92f, 12f, 4.83f),
        Hop(13.72f, 18f, 6.63f),
        Hop(19.72f, 23.8f, 8.33f),
        Hop(25.28f, 29.5f, 10.03f),
        Hop(31.35f, 35.5f, 8.23f),
        Hop(37.35f, 39.8f, 6.23f)
    )
    private var step = 0
    private var flying = false
    private var airborne = false
    var move = 0f
        private set
    var jump = false
        private set

    fun update(level: Level) {
        jump = false
        if (step >= hops.size || level.state != GameState.Playing) {
            move = 0f
            return
        }
        val hop = hops[step]
        if (flying) {
            if (!level.playerGrounded) airborne = true
            if (airborne && level.playerGrounded && abs(level.playerY - hop.landY) < .18f &&
                abs(level.playerX - hop.landX) < .5f) {
                step++
                flying = false
                move = 0f
                return
            }
            move = ((hop.landX - level.playerX) * 6f).coerceIn(-1f, 1f)
        } else {
            move = ((hop.launchX - level.playerX) * 6f).coerceIn(-1f, 1f)
            if (abs(level.playerX - hop.launchX) < .09f && level.playerGrounded) {
                jump = true
                flying = true
                airborne = false
                move = 1f
            }
        }
    }
}
