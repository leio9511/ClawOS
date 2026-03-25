package com.lobster.app

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.text.Editable
import android.text.TextWatcher
import android.util.Log
import android.view.View
import android.widget.EditText
import android.widget.Button
import android.widget.ImageButton
import android.widget.ScrollView
import android.widget.TextView
import androidx.appcompat.app.AppCompatActivity
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import dagger.hilt.android.AndroidEntryPoint
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import javax.inject.Inject

@AndroidEntryPoint
class MainActivity : AppCompatActivity() {
    
    companion object {
        private const val TAG = "MainActivity"
        private const val REQUEST_RECORD_PERMISSION = 1001
    }
    
    @Inject
    lateinit var voiceRecorder: VoiceRecorder
    
    private lateinit var statusText: TextView
    private lateinit var msgInput: EditText
    private lateinit var sendButton: ImageButton
    private lateinit var recordButton: ImageButton
    private lateinit var chatScroll: ScrollView
    private lateinit var connectionToggle: Button
    
    private var displayReceiver: CardDisplayReceiver? = null
    
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)
        
        statusText = findViewById(R.id.statusText)
        msgInput = findViewById(R.id.msgInput)
        sendButton = findViewById(R.id.sendButton)
        recordButton = findViewById(R.id.recordButton)
        chatScroll = findViewById(R.id.chatScroll)
        connectionToggle = findViewById(R.id.connectionToggle)
        
        setupInputArea()
        setupConnectionToggle()
        setupRecordButton()
        registerDisplayReceiver()
        checkPermissions()
        
        startLobsterService()
        
        appendChat("系统", "UI 2.1 启动成功。前台守护已开启。")
    }

    private fun setupConnectionToggle() {
        connectionToggle.setOnClickListener {
            if (BrainLink.isConnected()) {
                BrainLink.disconnect()
                connectionToggle.text = "未连接"
                connectionToggle.setTextColor(android.graphics.Color.WHITE)
                appendChat("系统", "已断开与主脑的连接。")
            } else {
                BrainLink.connect()
                connectionToggle.text = "连接中..."
                appendChat("系统", "已发起连接请求。")
            }
        }
        
        BrainLink.stateListener = { connected ->
            runOnUiThread {
                if (connected) {
                    connectionToggle.text = "已连接"
                    connectionToggle.setTextColor(android.graphics.Color.GREEN)
                } else {
                    connectionToggle.text = "未连接"
                    connectionToggle.setTextColor(android.graphics.Color.WHITE)
                }
            }
        }
        
        // Init state
        if (BrainLink.isConnected()) {
            connectionToggle.text = "已连接"
            connectionToggle.setTextColor(android.graphics.Color.GREEN)
        } else {
            connectionToggle.text = "未连接"
            connectionToggle.setTextColor(android.graphics.Color.WHITE)
        }
    }

    private fun startLobsterService() {
        val intent = Intent(this, MainService::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
    }

    private fun registerDisplayReceiver() {
        displayReceiver = CardDisplayReceiver { _, text, _ ->
            appendChat("主脑", text)
        }
        val filter = IntentFilter(CardDisplayReceiver.ACTION_DISPLAY_CARD)
        ContextCompat.registerReceiver(this, displayReceiver!!, filter, ContextCompat.RECEIVER_EXPORTED)
    }

    override fun onDestroy() {
        super.onDestroy()
        displayReceiver?.let { unregisterReceiver(it) }
    }

    private fun setupInputArea() {
        msgInput.addTextChangedListener(object : TextWatcher {
            override fun beforeTextChanged(s: CharSequence?, start: Int, count: Int, after: Int) {}
            override fun onTextChanged(s: CharSequence?, start: Int, before: Int, count: Int) {
                if (s.isNullOrEmpty()) {
                    sendButton.visibility = View.GONE
                    recordButton.visibility = View.VISIBLE
                } else {
                    sendButton.visibility = View.VISIBLE
                    recordButton.visibility = View.GONE
                }
            }
            override fun afterTextChanged(s: Editable?) {}
        })

        sendButton.setOnClickListener {
            val text = msgInput.text.toString().trim()
            if (text.isNotEmpty()) {
                appendChat("Boss", text)
                msgInput.text.clear()
                Log.d(TAG, "[TEXT_MESSAGE_SENT] text=$text")
                BrainLink.sendChat(text)
            }
        }
    }

    private fun appendChat(sender: String, message: String) {
        val time = SimpleDateFormat("HH:mm:ss", Locale.getDefault()).format(Date())
        val displayMessage = "[$time] $sender: $message"
        
        runOnUiThread {
            val currentText = statusText.text.toString()
            statusText.text = if (currentText.isEmpty() || currentText.contains("有什么可以帮您的")) {
                displayMessage
            } else {
                "$currentText\n\n$displayMessage"
            }
            chatScroll.post {
                chatScroll.fullScroll(ScrollView.FOCUS_DOWN)
            }
        }
    }
    
    private fun setupRecordButton() {
        recordButton.setOnTouchListener { _, event ->
            when (event.action) {
                android.view.MotionEvent.ACTION_DOWN -> {
                    if (!checkRecordPermission()) {
                        requestRecordPermission()
                        return@setOnTouchListener true
                    }
                    voiceRecorder.startRecording()
                    updateButtonState()
                }
                android.view.MotionEvent.ACTION_UP, android.view.MotionEvent.ACTION_CANCEL -> {
                    if (voiceRecorder.isRecording()) {
                        val file = voiceRecorder.stopRecording()
                        if (file != null) {
                            appendChat("Boss", "(语音指令已发送)")
                            BrainLink.sendAudio(file)
                        }
                    }
                    updateButtonState()
                }
            }
            true
        }
    }
    
    private fun updateButtonState() {
        if (voiceRecorder.isRecording()) {
            recordButton.setImageResource(android.R.drawable.ic_menu_close_clear_cancel)
            recordButton.setColorFilter(android.graphics.Color.RED)
        } else {
            recordButton.setImageResource(android.R.drawable.ic_btn_speak_now)
            recordButton.setColorFilter(android.graphics.Color.parseColor("#E94560"))
        }
    }
    
    private fun checkRecordPermission(): Boolean = 
        ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED

    private fun requestRecordPermission() = 
        ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.RECORD_AUDIO), REQUEST_RECORD_PERMISSION)
    
    private fun checkPermissions() {
        if (!checkRecordPermission()) {
            requestRecordPermission()
        }
    }
}
