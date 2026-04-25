#include "bsp_led.h"

void LED_Init(void)
{
    /* GPIO 时钟与引脚模式已由 MX_GPIO_Init() 完成配置，此处确保初始为熄灭状态 */
    LED_OFF();
}

void LED_Blink(uint32_t on_ms, uint32_t off_ms)
{
    LED_ON();
    HAL_Delay(on_ms);
    LED_OFF();
    HAL_Delay(off_ms);
}
