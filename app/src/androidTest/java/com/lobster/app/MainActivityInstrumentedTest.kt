package com.lobster.app

import androidx.test.espresso.Espresso.onView
import androidx.test.espresso.assertion.ViewAssertions.matches
import androidx.test.espresso.matcher.ViewMatchers.*
import androidx.test.ext.junit.rules.ActivityScenarioRule
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.filters.LargeTest
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

/**
 * MainActivity 仪器测试 (Espresso)
 * 
 * 在真实 Android 设备或模拟器上运行
 * 用于验证 UI 交互和集成测试
 */
@RunWith(AndroidJUnit4::class)
@LargeTest
class MainActivityInstrumentedTest {
    
    @get:Rule
    val activityRule = ActivityScenarioRule(MainActivity::class.java)
    
    @Test
    fun displayTitleInActivity() {
        // 验证标题 TextView 显示正确
        onView(withId(R.id.tvTitle))
            .check(matches(isDisplayed()))
            .check(matches(withText(R.string.app_name)))
    }
    
    @Test
    fun activityIsDisplayed() {
        // 验证 Activity 正确显示
        onView(withId(R.id.tvTitle))
            .check(matches(isDisplayed()))
    }
}
