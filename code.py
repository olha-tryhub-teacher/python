    # Умова перемоги (20 очок)
    if fire_player.score >= 20:
        winner_text = "Переміг Вогонь!"
        running = False
    elif water_player.score >= 20:
        winner_text = "Переміг Вода!"
        running = False


    # Виведення рахунку
    score_render = font.render(f"Вогонь: {fire_player.score} | Вода: {water_player.score}", True, (255, 255, 255))
    screen.blit(score_render, (80, 20))
