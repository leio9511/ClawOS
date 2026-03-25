package com.lobster.app

import android.app.AlertDialog
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log
import android.widget.Toast
import dagger.hilt.android.qualifiers.ApplicationContext
import javax.inject.Inject
import javax.inject.Singleton

/**
 * 卡片显示接收器 - 在 UI 线程上显示 Dialog
 * 
 * 需要 Activity 注册此接收器，或通过其他方式绑定到 UI 上下文
 */
class CardDisplayReceiver(
    private val onCardReceived: (title: String, text: String, type: String) -> Unit
) : BroadcastReceiver() {
    
    companion object {
        private const val TAG = "CardDisplayReceiver"
        
        const val ACTION_DISPLAY_CARD = "com.lobster.app.DISPLAY_CARD"
        const val EXTRA_TITLE = "title"
        const val EXTRA_TEXT = "text"
        const val EXTRA_TYPE = "type"
    }
    
    override fun onReceive(context: Context, intent: Intent) {
        Log.d(TAG, "Received display request")
        
        if (intent.action != ACTION_DISPLAY_CARD) {
            return
        }
        
        val title = intent.getStringExtra(EXTRA_TITLE) ?: "结果"
        val text = intent.getStringExtra(EXTRA_TEXT) ?: "(无内容)"
        val type = intent.getStringExtra(EXTRA_TYPE) ?: "info"
        
        // 回调给 Activity 显示 Dialog
        onCardReceived(title, text, type)
    }
}
