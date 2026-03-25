package com.lobster.app

import com.google.truth.Truth.assertThat
import org.junit.Test

/**
 * 单元测试示例
 * 
 * 使用 JUnit4 + Google Truth 断言库
 * 在 JVM 上直接运行，不需要 Android 设备
 */
class ExampleUnitTest {
    
    @Test
    fun `addition is correct`() {
        // Given
        val a = 2
        val b = 3
        
        // When
        val result = a + b
        
        // Then
        assertThat(result).isEqualTo(5)
    }
    
    @Test
    fun `string concatenation works`() {
        // Given
        val appName = "龙虾"
        
        // When & Then
        assertThat(appName).isNotEmpty()
        assertThat(appName.length).isEqualTo(2)
    }
}
