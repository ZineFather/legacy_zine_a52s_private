.class public Lcom/zinerom/settings/ZineRomAboutFragment;
.super Lcom/android/settings/SettingsPreferenceFragment;
.source "ZineRomAboutFragment.java"

# interfaces
.implements Landroid/content/DialogInterface$OnClickListener;
.implements Ljava/lang/Runnable;


# static fields
.field private static final KEY_RENDERER:Ljava/lang/String; = "zinerom_renderer"

.field private static final PERSIST_RENDERER:Ljava/lang/String; = "persist.zinerom.renderer"

.field private static final PROP_RENDERER:Ljava/lang/String; = "debug.hwui.renderer"


# instance fields
.field private volatile pendingAct:Landroidx/fragment/app/FragmentActivity;

.field private volatile pendingNoRoot:Z

.field private volatile pendingOnUi:Z

.field private volatile pendingSuccess:Z

.field private volatile pendingVulkan:Z

.field private volatile rendererBusy:Z


# direct methods
.method public constructor <init>()V
    .registers 1

    .line 18
    invoke-direct {p0}, Lcom/android/settings/SettingsPreferenceFragment;-><init>()V

    return-void
.end method

.method private applyRenderer(Landroidx/fragment/app/FragmentActivity;Z)V
    .registers 4

    .line 161
    iget-boolean v0, p0, Lcom/zinerom/settings/ZineRomAboutFragment;->rendererBusy:Z

    if-eqz v0, :cond_5

    return-void

    .line 162
    :cond_5
    const/4 v0, 0x1

    iput-boolean v0, p0, Lcom/zinerom/settings/ZineRomAboutFragment;->rendererBusy:Z

    .line 163
    iput-object p1, p0, Lcom/zinerom/settings/ZineRomAboutFragment;->pendingAct:Landroidx/fragment/app/FragmentActivity;

    .line 164
    iput-boolean p2, p0, Lcom/zinerom/settings/ZineRomAboutFragment;->pendingVulkan:Z

    .line 165
    const/4 p1, 0x0

    iput-boolean p1, p0, Lcom/zinerom/settings/ZineRomAboutFragment;->pendingOnUi:Z

    .line 166
    new-instance p1, Ljava/lang/Thread;

    invoke-direct {p1, p0}, Ljava/lang/Thread;-><init>(Ljava/lang/Runnable;)V

    invoke-virtual {p1}, Ljava/lang/Thread;->start()V

    .line 167
    return-void
.end method

.method private static formatOneUi(Ljava/lang/String;)Ljava/lang/String;
    .registers 4

    .line 65
    :try_start_0
    invoke-static {p0}, Ljava/lang/Integer;->parseInt(Ljava/lang/String;)I

    move-result v0

    .line 66
    div-int/lit16 v1, v0, 0x2710

    .line 67
    rem-int/lit16 v0, v0, 0x2710

    div-int/lit8 v0, v0, 0x64

    .line 68
    new-instance v2, Ljava/lang/StringBuilder;

    invoke-direct {v2}, Ljava/lang/StringBuilder;-><init>()V

    invoke-virtual {v2, v1}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;

    move-result-object v1

    const-string v2, "."

    invoke-virtual {v1, v2}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    invoke-virtual {v1, v0}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;

    move-result-object v0

    invoke-virtual {v0}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object p0
    :try_end_21
    .catchall {:try_start_0 .. :try_end_21} :catchall_22

    return-object p0

    .line 69
    :catchall_22
    move-exception v0

    .line 70
    return-object p0
.end method

.method private getProp(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;
    .registers 3

    .line 45
    invoke-static {p1, p2}, Landroid/os/SemSystemProperties;->get(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object p1

    .line 46
    if-nez p1, :cond_7

    goto :goto_8

    :cond_7
    move-object p2, p1

    :goto_8
    return-object p2
.end method

.method private getStringRes(Ljava/lang/String;)Ljava/lang/String;
    .registers 7

    .line 50
    invoke-virtual {p0}, Lcom/zinerom/settings/ZineRomAboutFragment;->getActivity()Landroidx/fragment/app/FragmentActivity;

    move-result-object v0

    .line 51
    const-string v1, ""

    if-nez v0, :cond_9

    return-object v1

    .line 52
    :cond_9
    invoke-virtual {v0}, Landroidx/fragment/app/FragmentActivity;->getResources()Landroid/content/res/Resources;

    move-result-object v2

    .line 53
    const-string v3, "string"

    invoke-virtual {v0}, Landroidx/fragment/app/FragmentActivity;->getPackageName()Ljava/lang/String;

    move-result-object v4

    invoke-virtual {v2, p1, v3, v4}, Landroid/content/res/Resources;->getIdentifier(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)I

    move-result p1

    .line 54
    if-nez p1, :cond_1a

    return-object v1

    .line 55
    :cond_1a
    invoke-virtual {v0, p1}, Landroidx/fragment/app/FragmentActivity;->getString(I)Ljava/lang/String;

    move-result-object p1

    return-object p1
.end method

.method private hasRoot()Z
    .registers 6

    .line 150
    const/4 v0, 0x0

    :try_start_1
    invoke-static {}, Ljava/lang/Runtime;->getRuntime()Ljava/lang/Runtime;

    move-result-object v1

    const-string v2, "su"

    const-string v3, "-c"

    const-string v4, "id"

    filled-new-array {v2, v3, v4}, [Ljava/lang/String;

    move-result-object v2

    invoke-virtual {v1, v2}, Ljava/lang/Runtime;->exec([Ljava/lang/String;)Ljava/lang/Process;

    move-result-object v1

    .line 151
    sget-object v2, Ljava/util/concurrent/TimeUnit;->SECONDS:Ljava/util/concurrent/TimeUnit;

    const-wide/16 v3, 0x14

    invoke-virtual {v1, v3, v4, v2}, Ljava/lang/Process;->waitFor(JLjava/util/concurrent/TimeUnit;)Z

    move-result v2

    .line 152
    if-eqz v2, :cond_22

    invoke-virtual {v1}, Ljava/lang/Process;->exitValue()I

    move-result v3

    goto :goto_23

    :cond_22
    const/4 v3, -0x1

    .line 153
    :goto_23
    if-nez v2, :cond_28

    invoke-virtual {v1}, Ljava/lang/Process;->destroy()V
    :try_end_28
    .catchall {:try_start_1 .. :try_end_28} :catchall_2e

    .line 154
    :cond_28
    if-eqz v2, :cond_2d

    if-nez v3, :cond_2d

    const/4 v0, 0x1

    :cond_2d
    return v0

    .line 155
    :catchall_2e
    move-exception v1

    .line 156
    return v0
.end method

.method private isVulkan()Z
    .registers 4

    .line 82
    const-string v0, "debug.hwui.renderer"

    const-string v1, ""

    invoke-direct {p0, v0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->getProp(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    invoke-virtual {v0}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object v0

    .line 83
    invoke-virtual {v0}, Ljava/lang/String;->length()I

    move-result v2

    if-nez v2, :cond_1c

    .line 84
    const-string v0, "persist.zinerom.renderer"

    invoke-direct {p0, v0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->getProp(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    invoke-virtual {v0}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object v0

    .line 86
    :cond_1c
    const-string v1, "skiavk"

    invoke-virtual {v1, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v1

    if-nez v1, :cond_2f

    const-string v1, "vulkan"

    invoke-virtual {v1, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v0

    if-eqz v0, :cond_2d

    goto :goto_2f

    :cond_2d
    const/4 v0, 0x0

    goto :goto_30

    :cond_2f
    :goto_2f
    const/4 v0, 0x1

    :goto_30
    return v0
.end method

.method private static kernelName(Ljava/lang/String;)Ljava/lang/String;
    .registers 2

    .line 75
    if-eqz p0, :cond_d

    const-string v0, "Zine-Kernel-Optimized"

    invoke-virtual {p0, v0}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result p0

    if-eqz p0, :cond_d

    .line 76
    const-string p0, "Zine Kernel Optimized"

    return-object p0

    .line 78
    :cond_d
    const-string p0, "Linux"

    return-object p0
.end method

.method private openUrl(Ljava/lang/String;)V
    .registers 4

    .line 124
    new-instance v0, Landroid/content/Intent;

    const-string v1, "android.intent.action.VIEW"

    invoke-static {p1}, Landroid/net/Uri;->parse(Ljava/lang/String;)Landroid/net/Uri;

    move-result-object p1

    invoke-direct {v0, v1, p1}, Landroid/content/Intent;-><init>(Ljava/lang/String;Landroid/net/Uri;)V

    .line 125
    invoke-virtual {p0}, Lcom/zinerom/settings/ZineRomAboutFragment;->getActivity()Landroidx/fragment/app/FragmentActivity;

    move-result-object p1

    .line 126
    if-eqz p1, :cond_14

    invoke-virtual {p1, v0}, Landroidx/fragment/app/FragmentActivity;->startActivity(Landroid/content/Intent;)V

    .line 127
    :cond_14
    return-void
.end method

.method private static resId(Landroidx/fragment/app/FragmentActivity;Ljava/lang/String;Ljava/lang/String;)I
    .registers 4

    .line 40
    if-nez p0, :cond_4

    const/4 p0, 0x0

    return p0

    .line 41
    :cond_4
    invoke-virtual {p0}, Landroidx/fragment/app/FragmentActivity;->getResources()Landroid/content/res/Resources;

    move-result-object v0

    invoke-virtual {p0}, Landroidx/fragment/app/FragmentActivity;->getPackageName()Ljava/lang/String;

    move-result-object p0

    invoke-virtual {v0, p1, p2, p0}, Landroid/content/res/Resources;->getIdentifier(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)I

    move-result p0

    return p0
.end method

.method private setSummary(Ljava/lang/String;Ljava/lang/String;)V
    .registers 3

    .line 59
    invoke-virtual {p0, p1}, Lcom/zinerom/settings/ZineRomAboutFragment;->findPreference(Ljava/lang/CharSequence;)Landroidx/preference/Preference;

    move-result-object p1

    .line 60
    if-eqz p1, :cond_9

    invoke-virtual {p1, p2}, Landroidx/preference/Preference;->setSummary(Ljava/lang/CharSequence;)V

    .line 61
    :cond_9
    return-void
.end method

.method private showRendererDialog()V
    .registers 4

    .line 130
    invoke-virtual {p0}, Lcom/zinerom/settings/ZineRomAboutFragment;->getActivity()Landroidx/fragment/app/FragmentActivity;

    move-result-object v0

    .line 131
    if-nez v0, :cond_7

    return-void

    .line 132
    :cond_7
    invoke-direct {p0}, Lcom/zinerom/settings/ZineRomAboutFragment;->isVulkan()Z

    move-result v1

    .line 133
    new-instance v2, Landroid/app/AlertDialog$Builder;

    invoke-direct {v2, v0}, Landroid/app/AlertDialog$Builder;-><init>(Landroid/content/Context;)V

    .line 134
    const-string v0, "zinerom_renderer_title"

    invoke-direct {p0, v0}, Lcom/zinerom/settings/ZineRomAboutFragment;->getStringRes(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    invoke-virtual {v2, v0}, Landroid/app/AlertDialog$Builder;->setTitle(Ljava/lang/CharSequence;)Landroid/app/AlertDialog$Builder;

    .line 135
    if-nez v1, :cond_1e

    .line 136
    const-string v0, "zinerom_renderer_confirm_vulkan"

    goto :goto_20

    .line 137
    :cond_1e
    const-string v0, "zinerom_renderer_confirm_opengl"

    .line 135
    :goto_20
    invoke-direct {p0, v0}, Lcom/zinerom/settings/ZineRomAboutFragment;->getStringRes(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    invoke-virtual {v2, v0}, Landroid/app/AlertDialog$Builder;->setMessage(Ljava/lang/CharSequence;)Landroid/app/AlertDialog$Builder;

    .line 138
    const-string v0, "zinerom_renderer_apply"

    invoke-direct {p0, v0}, Lcom/zinerom/settings/ZineRomAboutFragment;->getStringRes(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    invoke-virtual {v2, v0, p0}, Landroid/app/AlertDialog$Builder;->setPositiveButton(Ljava/lang/CharSequence;Landroid/content/DialogInterface$OnClickListener;)Landroid/app/AlertDialog$Builder;

    .line 139
    const-string v0, "zinerom_renderer_cancel"

    invoke-direct {p0, v0}, Lcom/zinerom/settings/ZineRomAboutFragment;->getStringRes(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    const/4 v1, 0x0

    invoke-virtual {v2, v0, v1}, Landroid/app/AlertDialog$Builder;->setNegativeButton(Ljava/lang/CharSequence;Landroid/content/DialogInterface$OnClickListener;)Landroid/app/AlertDialog$Builder;

    .line 140
    invoke-virtual {v2}, Landroid/app/AlertDialog$Builder;->show()Landroid/app/AlertDialog;

    .line 141
    return-void
.end method

.method private updateRendererSummary()V
    .registers 3

    .line 90
    invoke-direct {p0}, Lcom/zinerom/settings/ZineRomAboutFragment;->isVulkan()Z

    move-result v0

    if-eqz v0, :cond_9

    .line 91
    const-string v0, "zinerom_renderer_summary_vulkan"

    goto :goto_b

    .line 92
    :cond_9
    const-string v0, "zinerom_renderer_summary_opengl"

    .line 90
    :goto_b
    invoke-direct {p0, v0}, Lcom/zinerom/settings/ZineRomAboutFragment;->getStringRes(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    const-string v1, "zinerom_renderer"

    invoke-direct {p0, v1, v0}, Lcom/zinerom/settings/ZineRomAboutFragment;->setSummary(Ljava/lang/String;Ljava/lang/String;)V

    .line 93
    return-void
.end method


# virtual methods
.method public getMetricsCategory()I
    .registers 2

    .line 32
    const/4 v0, 0x0

    return v0
.end method

.method public getPreferenceScreenResId()I
    .registers 4

    .line 36
    invoke-virtual {p0}, Lcom/zinerom/settings/ZineRomAboutFragment;->getActivity()Landroidx/fragment/app/FragmentActivity;

    move-result-object v0

    const-string v1, "zinerom_about_settings"

    const-string v2, "xml"

    invoke-static {v0, v1, v2}, Lcom/zinerom/settings/ZineRomAboutFragment;->resId(Landroidx/fragment/app/FragmentActivity;Ljava/lang/String;Ljava/lang/String;)I

    move-result v0

    return v0
.end method

.method public onClick(Landroid/content/DialogInterface;I)V
    .registers 3

    .line 144
    invoke-virtual {p0}, Lcom/zinerom/settings/ZineRomAboutFragment;->getActivity()Landroidx/fragment/app/FragmentActivity;

    move-result-object p1

    .line 145
    if-eqz p1, :cond_f

    invoke-direct {p0}, Lcom/zinerom/settings/ZineRomAboutFragment;->isVulkan()Z

    move-result p2

    xor-int/lit8 p2, p2, 0x1

    invoke-direct {p0, p1, p2}, Lcom/zinerom/settings/ZineRomAboutFragment;->applyRenderer(Landroidx/fragment/app/FragmentActivity;Z)V

    .line 146
    :cond_f
    return-void
.end method

.method public onCreate(Landroid/os/Bundle;)V
    .registers 3

    .line 96
    invoke-super {p0, p1}, Lcom/android/settings/SettingsPreferenceFragment;->onCreate(Landroid/os/Bundle;)V

    .line 97
    invoke-virtual {p0}, Lcom/zinerom/settings/ZineRomAboutFragment;->getActivity()Landroidx/fragment/app/FragmentActivity;

    move-result-object p1

    .line 98
    if-eqz p1, :cond_12

    const-string v0, "zinerom_about_title"

    invoke-direct {p0, v0}, Lcom/zinerom/settings/ZineRomAboutFragment;->getStringRes(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    invoke-virtual {p1, v0}, Landroidx/fragment/app/FragmentActivity;->setTitle(Ljava/lang/CharSequence;)V

    .line 99
    :cond_12
    return-void
.end method

.method public onPreferenceTreeClick(Landroidx/preference/Preference;)Z
    .registers 5

    .line 212
    if-eqz p1, :cond_5b

    .line 213
    invoke-virtual {p1}, Landroidx/preference/Preference;->getKey()Ljava/lang/String;

    move-result-object v0

    .line 214
    const-string v1, "zinerom_renderer"

    invoke-virtual {v1, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v1

    const/4 v2, 0x1

    if-eqz v1, :cond_13

    .line 215
    invoke-direct {p0}, Lcom/zinerom/settings/ZineRomAboutFragment;->showRendererDialog()V

    .line 216
    return v2

    .line 218
    :cond_13
    const-string v1, "zinerom_support_group"

    invoke-virtual {v1, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v1

    if-eqz v1, :cond_25

    .line 219
    const-string p1, "zinerom_support_group_url"

    invoke-direct {p0, p1}, Lcom/zinerom/settings/ZineRomAboutFragment;->getStringRes(Ljava/lang/String;)Ljava/lang/String;

    move-result-object p1

    invoke-direct {p0, p1}, Lcom/zinerom/settings/ZineRomAboutFragment;->openUrl(Ljava/lang/String;)V

    .line 220
    return v2

    .line 222
    :cond_25
    const-string v1, "zinerom_telegram_group"

    invoke-virtual {v1, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v1

    if-eqz v1, :cond_37

    .line 223
    const-string p1, "zinerom_telegram_group_url"

    invoke-direct {p0, p1}, Lcom/zinerom/settings/ZineRomAboutFragment;->getStringRes(Ljava/lang/String;)Ljava/lang/String;

    move-result-object p1

    invoke-direct {p0, p1}, Lcom/zinerom/settings/ZineRomAboutFragment;->openUrl(Ljava/lang/String;)V

    .line 224
    return v2

    .line 226
    :cond_37
    const-string v1, "zinerom_updates_channel"

    invoke-virtual {v1, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v1

    if-eqz v1, :cond_49

    .line 227
    const-string p1, "zinerom_updates_channel_url"

    invoke-direct {p0, p1}, Lcom/zinerom/settings/ZineRomAboutFragment;->getStringRes(Ljava/lang/String;)Ljava/lang/String;

    move-result-object p1

    invoke-direct {p0, p1}, Lcom/zinerom/settings/ZineRomAboutFragment;->openUrl(Ljava/lang/String;)V

    .line 228
    return v2

    .line 230
    :cond_49
    const-string v1, "zinerom_report_bug"

    invoke-virtual {v1, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v0

    if-eqz v0, :cond_5b

    .line 231
    const-string p1, "zinerom_report_bug_url"

    invoke-direct {p0, p1}, Lcom/zinerom/settings/ZineRomAboutFragment;->getStringRes(Ljava/lang/String;)Ljava/lang/String;

    move-result-object p1

    invoke-direct {p0, p1}, Lcom/zinerom/settings/ZineRomAboutFragment;->openUrl(Ljava/lang/String;)V

    .line 232
    return v2

    .line 235
    :cond_5b
    invoke-super {p0, p1}, Lcom/android/settings/SettingsPreferenceFragment;->onPreferenceTreeClick(Landroidx/preference/Preference;)Z

    move-result p1

    return p1
.end method

.method public onResume()V
    .registers 4

    .line 102
    invoke-super {p0}, Lcom/android/settings/SettingsPreferenceFragment;->onResume()V

    .line 104
    const-string v0, "ro.zinerom.version"

    const-string v1, ""

    invoke-direct {p0, v0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->getProp(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    .line 105
    invoke-static {v0}, Landroid/text/TextUtils;->isEmpty(Ljava/lang/CharSequence;)Z

    move-result v2

    if-eqz v2, :cond_19

    .line 106
    const-string v0, "ro.unica.version"

    const-string v2, "ZineROM OneUI 7"

    invoke-direct {p0, v0, v2}, Lcom/zinerom/settings/ZineRomAboutFragment;->getProp(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    .line 108
    :cond_19
    const-string v2, "zinerom_rom_version"

    invoke-direct {p0, v2, v0}, Lcom/zinerom/settings/ZineRomAboutFragment;->setSummary(Ljava/lang/String;Ljava/lang/String;)V

    .line 109
    const-string v0, "zinerom_android_version"

    sget-object v2, Landroid/os/Build$VERSION;->RELEASE:Ljava/lang/String;

    invoke-direct {p0, v0, v2}, Lcom/zinerom/settings/ZineRomAboutFragment;->setSummary(Ljava/lang/String;Ljava/lang/String;)V

    .line 110
    const-string v0, "ro.build.version.oneui"

    invoke-direct {p0, v0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->getProp(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    invoke-static {v0}, Lcom/zinerom/settings/ZineRomAboutFragment;->formatOneUi(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    const-string v2, "zinerom_oneui_version"

    invoke-direct {p0, v2, v0}, Lcom/zinerom/settings/ZineRomAboutFragment;->setSummary(Ljava/lang/String;Ljava/lang/String;)V

    .line 111
    const-string v0, "zinerom_build_number"

    sget-object v2, Landroid/os/Build;->DISPLAY:Ljava/lang/String;

    invoke-direct {p0, v0, v2}, Lcom/zinerom/settings/ZineRomAboutFragment;->setSummary(Ljava/lang/String;Ljava/lang/String;)V

    .line 112
    const-string v0, "zinerom_security_patch"

    sget-object v2, Landroid/os/Build$VERSION;->SECURITY_PATCH:Ljava/lang/String;

    invoke-direct {p0, v0, v2}, Lcom/zinerom/settings/ZineRomAboutFragment;->setSummary(Ljava/lang/String;Ljava/lang/String;)V

    .line 114
    const-string v0, "os.version"

    invoke-static {v0}, Ljava/lang/System;->getProperty(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    .line 115
    if-nez v0, :cond_4b

    goto :goto_4c

    :cond_4b
    move-object v1, v0

    .line 116
    :goto_4c
    const-string v0, "zinerom_kernel_version"

    invoke-direct {p0, v0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->setSummary(Ljava/lang/String;Ljava/lang/String;)V

    .line 117
    const-string v0, "zinerom_kernel_name"

    invoke-static {v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->kernelName(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v1

    invoke-direct {p0, v0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->setSummary(Ljava/lang/String;Ljava/lang/String;)V

    .line 118
    const-string v0, "zinerom_device_model"

    sget-object v1, Landroid/os/Build;->MODEL:Ljava/lang/String;

    invoke-direct {p0, v0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->setSummary(Ljava/lang/String;Ljava/lang/String;)V

    .line 120
    invoke-direct {p0}, Lcom/zinerom/settings/ZineRomAboutFragment;->updateRendererSummary()V

    .line 121
    return-void
.end method

.method public run()V
    .registers 8

    .line 170
    iget-object v0, p0, Lcom/zinerom/settings/ZineRomAboutFragment;->pendingAct:Landroidx/fragment/app/FragmentActivity;

    .line 171
    iget-boolean v1, p0, Lcom/zinerom/settings/ZineRomAboutFragment;->pendingOnUi:Z

    const/4 v2, 0x1

    const/4 v3, 0x0

    if-eqz v1, :cond_3f

    .line 172
    iput-boolean v3, p0, Lcom/zinerom/settings/ZineRomAboutFragment;->pendingOnUi:Z

    .line 173
    iput-boolean v3, p0, Lcom/zinerom/settings/ZineRomAboutFragment;->rendererBusy:Z

    .line 174
    if-eqz v0, :cond_3e

    .line 175
    iget-boolean v1, p0, Lcom/zinerom/settings/ZineRomAboutFragment;->pendingSuccess:Z

    if-eqz v1, :cond_2a

    .line 176
    invoke-direct {p0}, Lcom/zinerom/settings/ZineRomAboutFragment;->updateRendererSummary()V

    .line 177
    iget-boolean v1, p0, Lcom/zinerom/settings/ZineRomAboutFragment;->pendingVulkan:Z

    if-eqz v1, :cond_1c

    .line 178
    const-string v1, "zinerom_renderer_applied_vulkan"

    goto :goto_1e

    .line 179
    :cond_1c
    const-string v1, "zinerom_renderer_applied_opengl"

    .line 177
    :goto_1e
    invoke-direct {p0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->getStringRes(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v1

    invoke-static {v0, v1, v2}, Landroid/widget/Toast;->makeText(Landroid/content/Context;Ljava/lang/CharSequence;I)Landroid/widget/Toast;

    move-result-object v0

    .line 179
    invoke-virtual {v0}, Landroid/widget/Toast;->show()V

    goto :goto_3e

    .line 181
    :cond_2a
    iget-boolean v1, p0, Lcom/zinerom/settings/ZineRomAboutFragment;->pendingNoRoot:Z

    if-eqz v1, :cond_31

    .line 182
    const-string v1, "zinerom_renderer_no_root"

    goto :goto_33

    .line 183
    :cond_31
    const-string v1, "zinerom_renderer_failed"

    .line 181
    :goto_33
    invoke-direct {p0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->getStringRes(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v1

    invoke-static {v0, v1, v2}, Landroid/widget/Toast;->makeText(Landroid/content/Context;Ljava/lang/CharSequence;I)Landroid/widget/Toast;

    move-result-object v0

    .line 183
    invoke-virtual {v0}, Landroid/widget/Toast;->show()V

    .line 186
    :cond_3e
    :goto_3e
    return-void

    .line 189
    :cond_3f
    invoke-direct {p0}, Lcom/zinerom/settings/ZineRomAboutFragment;->hasRoot()Z

    move-result v1

    .line 190
    xor-int/lit8 v4, v1, 0x1

    iput-boolean v4, p0, Lcom/zinerom/settings/ZineRomAboutFragment;->pendingNoRoot:Z

    .line 191
    if-nez v1, :cond_4a

    .line 192
    goto :goto_97

    .line 194
    :cond_4a
    iget-boolean v1, p0, Lcom/zinerom/settings/ZineRomAboutFragment;->pendingVulkan:Z

    if-eqz v1, :cond_51

    const-string v1, "skiavk"

    goto :goto_53

    :cond_51
    const-string v1, "skiagl"

    .line 195
    :goto_53
    new-instance v4, Ljava/lang/StringBuilder;

    invoke-direct {v4}, Ljava/lang/StringBuilder;-><init>()V

    const-string v5, "setprop persist.zinerom.renderer "

    invoke-virtual {v4, v5}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v4

    invoke-virtual {v4, v1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v4

    const-string v5, " 2>/dev/null; setprop debug.hwui.renderer "

    invoke-virtual {v4, v5}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v4

    invoke-virtual {v4, v1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    const-string v4, " 2>/dev/null; true"

    invoke-virtual {v1, v4}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    invoke-virtual {v1}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v1

    .line 199
    :try_start_76
    invoke-static {}, Ljava/lang/Runtime;->getRuntime()Ljava/lang/Runtime;

    move-result-object v4

    const-string v5, "su"

    const-string v6, "-c"

    filled-new-array {v5, v6, v1}, [Ljava/lang/String;

    move-result-object v1

    invoke-virtual {v4, v1}, Ljava/lang/Runtime;->exec([Ljava/lang/String;)Ljava/lang/Process;

    move-result-object v1

    .line 200
    sget-object v4, Ljava/util/concurrent/TimeUnit;->SECONDS:Ljava/util/concurrent/TimeUnit;

    const-wide/16 v5, 0x14

    invoke-virtual {v1, v5, v6, v4}, Ljava/lang/Process;->waitFor(JLjava/util/concurrent/TimeUnit;)Z

    move-result v4

    .line 201
    if-nez v4, :cond_93

    invoke-virtual {v1}, Ljava/lang/Process;->destroy()V
    :try_end_93
    .catchall {:try_start_76 .. :try_end_93} :catchall_95

    .line 204
    :cond_93
    move v3, v4

    goto :goto_97

    .line 202
    :catchall_95
    move-exception v1

    .line 203
    nop

    .line 206
    :goto_97
    iput-boolean v3, p0, Lcom/zinerom/settings/ZineRomAboutFragment;->pendingSuccess:Z

    .line 207
    iput-boolean v2, p0, Lcom/zinerom/settings/ZineRomAboutFragment;->pendingOnUi:Z

    .line 208
    if-eqz v0, :cond_a0

    invoke-virtual {v0, p0}, Landroidx/fragment/app/FragmentActivity;->runOnUiThread(Ljava/lang/Runnable;)V

    .line 209
    :cond_a0
    return-void
.end method
