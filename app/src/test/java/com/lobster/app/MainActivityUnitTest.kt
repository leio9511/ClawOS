package com.lobster.app

import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import com.google.truth.Truth.assertThat

/**
 * MainActivity 单元测试 (Robolectric)
 * 
 * 使用 Robolectric 在 JVM 上模拟 Android 环境
 * 适合快速迭代开发的 TDD 流程
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [28, 29, 30, 31, 32, 33, 34])
class MainActivityUnitTest {
    
    private lateinit var activity: MainActivity
    
    @Before
    fun setUp() {
        // 使用 Robolectric 创建 Activity
        activity = Robolectric.buildActivity(MainActivity::class.java)
            .create()
            .resume()
            .get()
    }
    
    @Test
    fun `activity should not be null`() {
        assertThat(activity).isNotNull()
    }
    
    @Test
    fun `activity should have correct title`() {
        assertThat(activity.title).isEqualTo(activity.getString(R.string.app_name))
    }
}
