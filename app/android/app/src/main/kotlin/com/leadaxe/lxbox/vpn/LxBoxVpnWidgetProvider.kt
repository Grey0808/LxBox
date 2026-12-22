package com.leadaxe.lxbox.vpn

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.VpnService
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.widget.RemoteViews
import android.widget.Toast
import com.leadaxe.lxbox.MainActivity
import com.leadaxe.lxbox.R

class LxBoxVpnWidgetProvider : AppWidgetProvider() {

    companion object {
        private const val TAG = "LxBoxVpnWidget"
        const val ACTION_TOGGLE_VPN = "com.leadaxe.lxbox.action.WIDGET_TOGGLE_VPN"
        private val mainHandler = Handler(Looper.getMainLooper())

        fun refreshAll(ctx: Context, override: VpnStatus? = null) {
            runCatching {
                val appCtx = ctx.applicationContext
                val manager = AppWidgetManager.getInstance(appCtx)
                val component = ComponentName(appCtx, LxBoxVpnWidgetProvider::class.java)
                val ids = manager.getAppWidgetIds(component)
                if (ids.isEmpty()) return
                val views = buildViews(appCtx, override)
                for (id in ids) {
                    manager.updateAppWidget(id, views)
                }
            }.onFailure {
                Log.w(TAG, "refreshAll failed: ${it.message}")
            }
        }

        private fun buildViews(ctx: Context, override: VpnStatus?): RemoteViews {
            val effective = override ?: TunnelState.status
            val (bgRes, iconRes, statusText) = when (effective) {
                VpnStatus.Started ->
                    Triple(
                        R.drawable.lxbox_widget_bg_on,
                        R.drawable.ic_lxbox_widget_stop,
                        L10n.str(ctx, R.string.status_connected),
                    )
                VpnStatus.Starting ->
                    Triple(
                        R.drawable.lxbox_widget_bg_on,
                        R.drawable.ic_lxbox_widget_stop,
                        L10n.str(ctx, R.string.tile_status_connecting),
                    )
                VpnStatus.Stopping ->
                    Triple(
                        R.drawable.lxbox_widget_bg_off,
                        R.drawable.ic_lxbox_widget_play,
                        L10n.str(ctx, R.string.tile_status_stopping),
                    )
                VpnStatus.Stopped ->
                    Triple(
                        R.drawable.lxbox_widget_bg_off,
                        R.drawable.ic_lxbox_widget_play,
                        L10n.str(ctx, R.string.tile_status_disconnected),
                    )
            }
            val toggleIntent = Intent(ctx, LxBoxVpnWidgetProvider::class.java).apply {
                action = ACTION_TOGGLE_VPN
            }
            val pendingIntent = PendingIntent.getBroadcast(
                ctx,
                0,
                toggleIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            return RemoteViews(ctx.packageName, R.layout.lxbox_vpn_widget).apply {
                setInt(R.id.widget_root, "setBackgroundResource", bgRes)
                setImageViewResource(R.id.widget_icon, iconRes)
                setContentDescription(R.id.widget_root, statusText)
                setOnClickPendingIntent(R.id.widget_root, pendingIntent)
            }
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        val views = buildViews(context.applicationContext, null)
        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(id, views)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action != ACTION_TOGGLE_VPN) return
        val appCtx = context.applicationContext
        val cur = TunnelState.status
        Log.d(TAG, "ACTION_TOGGLE_VPN status=${cur.name}")
        when (cur) {
            VpnStatus.Stopped -> {
                val needConsent = BootReceiver.hasTun(appCtx) && VpnService.prepare(appCtx) != null
                if (needConsent) {
                    mainHandler.post {
                        Toast.makeText(
                            appCtx,
                            L10n.str(appCtx, R.string.qc_first_open),
                            Toast.LENGTH_SHORT,
                        ).show()
                    }
                    val launchIntent = Intent(appCtx, MainActivity::class.java).apply {
                        putExtra("action", "connect")
                        addFlags(
                            Intent.FLAG_ACTIVITY_NEW_TASK or
                                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                                Intent.FLAG_ACTIVITY_SINGLE_TOP,
                        )
                    }
                    appCtx.startActivity(launchIntent)
                } else {
                    refreshAll(appCtx, override = VpnStatus.Started)
                    BoxVpnService.start(appCtx)
                }
            }
            VpnStatus.Started -> {
                refreshAll(appCtx, override = VpnStatus.Stopped)
                BoxVpnService.stop(appCtx)
            }
            else -> {
                refreshAll(appCtx)
            }
        }
    }
}
