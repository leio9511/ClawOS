package com.lobster.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log
import org.json.JSONObject

/**
 * 广播接收器 - 接收新加坡主脑发来的转文字结果
 */
class CardReceiver : BroadcastReceiver() {
    
    companion object {
        private const val TAG = "CardReceiver"
        const val ACTION_SHOW_CARD = "com.lobster.app.SHOW_CARD"
    }
    
    override fun onReceive(context: Context, intent: Intent) {
        Log.d(TAG, "Received broadcast: ${intent.action}")
        
        // 获取文字内容
        val text = intent.getStringExtra("text") ?: 
                   intent.getStringExtra("card_json")?.let { 
                       try { JSONObject(it).optString("text") } catch(e:Exception) { null } 
                   } ?: "(无内容)"

        Log.d(TAG, "Parsing text: $text")
        
        // 发送内部广播给 MainActivity
        val displayIntent = Intent(CardDisplayReceiver.ACTION_DISPLAY_CARD).apply {
            putExtra(CardDisplayReceiver.EXTRA_TEXT, text)
            setPackage(context.packageName)
        }
        context.sendBroadcast(displayIntent)
    }
}
