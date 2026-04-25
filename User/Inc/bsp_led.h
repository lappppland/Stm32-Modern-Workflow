#ifndef __BSP_LED_H
#define __BSP_LED_H

#include "main.h"

/* PC13 引脚定义 */
#define LED_PIN     GPIO_PIN_13
#define LED_PORT    GPIOC

/* PC13 低电平点亮，高电平熄灭 */
#define LED_ON()    HAL_GPIO_WritePin(LED_PORT, LED_PIN, GPIO_PIN_RESET)
#define LED_OFF()   HAL_GPIO_WritePin(LED_PORT, LED_PIN, GPIO_PIN_SET)
#define LED_TOGGLE() HAL_GPIO_TogglePin(LED_PORT, LED_PIN)

void LED_Init(void);
void LED_Blink(uint32_t on_ms, uint32_t off_ms);

#endif /* __BSP_LED_H */
