.class public Lcom/zinerom/settings/ZineRomAboutFragment;
.super Lcom/android/settings/SettingsPreferenceFragment;
.source "ZineRomAboutFragment.java"


# direct methods
.method public constructor <init>()V
    .locals 0

    invoke-direct {p0}, Lcom/android/settings/SettingsPreferenceFragment;-><init>()V

    return-void
.end method

.method private getProp(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;
    .locals 0

    invoke-static {p1, p2}, Landroid/os/SemSystemProperties;->get(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object p0

    return-object p0
.end method

.method private getStringRes(Ljava/lang/String;)Ljava/lang/String;
    .locals 4

    invoke-virtual {p0}, Lcom/zinerom/settings/ZineRomAboutFragment;->getActivity()Landroidx/fragment/app/FragmentActivity;

    move-result-object v0

    invoke-virtual {v0}, Landroid/app/Activity;->getResources()Landroid/content/res/Resources;

    move-result-object v1

    const-string v2, "string"

    invoke-virtual {v0}, Landroid/app/Activity;->getPackageName()Ljava/lang/String;

    move-result-object v3

    invoke-virtual {v1, p1, v2, v3}, Landroid/content/res/Resources;->getIdentifier(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)I

    move-result v1

    invoke-virtual {v0, v1}, Landroid/app/Activity;->getString(I)Ljava/lang/String;

    move-result-object v0

    return-object v0
.end method

.method private setSummary(Ljava/lang/String;Ljava/lang/String;)V
    .locals 1

    invoke-virtual {p0, p1}, Landroidx/preference/PreferenceFragmentCompat;->findPreference(Ljava/lang/CharSequence;)Landroidx/preference/Preference;

    move-result-object v0

    if-eqz v0, :done

    invoke-virtual {v0, p2}, Landroidx/preference/Preference;->setSummary(Ljava/lang/CharSequence;)V

    :done
    return-void
.end method

.method private formatOneUi(Ljava/lang/String;)Ljava/lang/String;
    .locals 5

    :try_start
    invoke-static {p1}, Ljava/lang/Integer;->parseInt(Ljava/lang/String;)I

    move-result v0
    :try_end
    .catch Ljava/lang/NumberFormatException; {:try_start .. :try_end} :fallback

    div-int/lit16 v1, v0, 0x2710

    rem-int/lit16 v2, v0, 0x2710

    div-int/lit8 v2, v2, 0x64

    new-instance v3, Ljava/lang/StringBuilder;

    invoke-direct {v3}, Ljava/lang/StringBuilder;-><init>()V

    invoke-virtual {v3, v1}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;

    const-string v4, "."

    invoke-virtual {v3, v4}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    invoke-virtual {v3, v2}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;

    invoke-virtual {v3}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v0

    return-object v0

    :fallback
    return-object p1
.end method

.method private kernelName(Ljava/lang/String;)Ljava/lang/String;
    .locals 2

    const-string v0, "Zine-Kernel-Optimized"

    invoke-virtual {p1, v0}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v1

    if-eqz v1, :not_zine

    const-string v0, "Zine Kernel Optimized"

    return-object v0

    :not_zine
    const-string v0, "bone-machine"

    invoke-virtual {p1, v0}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v1

    if-eqz v1, :not_ksu

    const-string v0, "Zine Kernel (KernelSU Next)"

    return-object v0

    :not_ksu
    const-string v0, "Linux"

    return-object v0
.end method

.method private setPowerMode(Ljava/lang/String;)V
    .locals 2

    const-string v0, "persist.sys.zinerom.power_mode"

    invoke-static {v0, p1}, Landroid/os/SystemProperties;->set(Ljava/lang/String;Ljava/lang/String;)V

    invoke-direct {p0}, Lcom/zinerom/settings/ZineRomAboutFragment;->updatePowerModeSummaries()V

    return-void
.end method

.method private updatePowerModeSummary(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V
    .locals 3

    invoke-direct {p0, p3}, Lcom/zinerom/settings/ZineRomAboutFragment;->getStringRes(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    invoke-virtual {p2, p4}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v1

    if-eqz v1, :not_active

    new-instance v1, Ljava/lang/StringBuilder;

    invoke-direct {v1}, Ljava/lang/StringBuilder;-><init>()V

    invoke-virtual {v1, v0}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    const-string v2, " • "

    invoke-virtual {v1, v2}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    const-string v2, "zinerom_power_active"

    invoke-direct {p0, v2}, Lcom/zinerom/settings/ZineRomAboutFragment;->getStringRes(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v2

    invoke-virtual {v1, v2}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    invoke-virtual {v1}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v0

    :not_active
    invoke-direct {p0, p1, v0}, Lcom/zinerom/settings/ZineRomAboutFragment;->setSummary(Ljava/lang/String;Ljava/lang/String;)V

    return-void
.end method

.method private updatePowerModeSummaries()V
    .locals 4

    const-string v0, "persist.sys.zinerom.power_mode"

    const-string v1, "balanced"

    invoke-direct {p0, v0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->getProp(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    const-string v1, "zinerom_power_performance"

    const-string v2, "performance"

    const-string v3, "zinerom_power_performance_summary"

    invoke-direct {p0, v1, v2, v3, v0}, Lcom/zinerom/settings/ZineRomAboutFragment;->updatePowerModeSummary(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V

    const-string v1, "zinerom_power_balanced"

    const-string v2, "balanced"

    const-string v3, "zinerom_power_balanced_summary"

    invoke-direct {p0, v1, v2, v3, v0}, Lcom/zinerom/settings/ZineRomAboutFragment;->updatePowerModeSummary(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V

    const-string v1, "zinerom_power_battery"

    const-string v2, "battery"

    const-string v3, "zinerom_power_battery_summary"

    invoke-direct {p0, v1, v2, v3, v0}, Lcom/zinerom/settings/ZineRomAboutFragment;->updatePowerModeSummary(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V

    return-void
.end method


# virtual methods
.method public getMetricsCategory()I
    .locals 1

    const/4 v0, 0x0

    return v0
.end method

.method public getPreferenceScreenResId()I
    .locals 4

    invoke-virtual {p0}, Lcom/zinerom/settings/ZineRomAboutFragment;->getActivity()Landroidx/fragment/app/FragmentActivity;

    move-result-object v0

    invoke-virtual {v0}, Landroid/app/Activity;->getResources()Landroid/content/res/Resources;

    move-result-object v1

    const-string v2, "zinerom_about_settings"

    const-string v3, "xml"

    invoke-virtual {v0}, Landroid/app/Activity;->getPackageName()Ljava/lang/String;

    move-result-object v0

    invoke-virtual {v1, v2, v3, v0}, Landroid/content/res/Resources;->getIdentifier(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)I

    move-result v0

    return v0
.end method

.method public onCreate(Landroid/os/Bundle;)V
    .locals 2

    invoke-super {p0, p1}, Lcom/android/settings/SettingsPreferenceFragment;->onCreate(Landroid/os/Bundle;)V

    invoke-virtual {p0}, Lcom/zinerom/settings/ZineRomAboutFragment;->getActivity()Landroidx/fragment/app/FragmentActivity;

    move-result-object v0

    const-string v1, "zinerom_about_title"

    invoke-direct {p0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->getStringRes(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v1

    invoke-virtual {v0, v1}, Landroid/app/Activity;->setTitle(Ljava/lang/CharSequence;)V

    return-void
.end method

.method public onResume()V
    .locals 4

    invoke-super {p0}, Lcom/android/settings/SettingsPreferenceFragment;->onResume()V

    const-string v0, "zinerom_rom_version"

    const-string v1, "ro.zinerom.version"

    const-string v2, ""

    invoke-direct {p0, v1, v2}, Lcom/zinerom/settings/ZineRomAboutFragment;->getProp(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v1

    invoke-static {v1}, Landroid/text/TextUtils;->isEmpty(Ljava/lang/CharSequence;)Z

    move-result v2

    if-eqz v2, :rom_ok

    const-string v1, "ro.build.display.id"

    const-string v2, "ZineROM OneUI 7"

    invoke-direct {p0, v1, v2}, Lcom/zinerom/settings/ZineRomAboutFragment;->getProp(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v1

    :rom_ok
    invoke-direct {p0, v0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->setSummary(Ljava/lang/String;Ljava/lang/String;)V

    const-string v0, "zinerom_android_version"

    sget-object v1, Landroid/os/Build$VERSION;->RELEASE:Ljava/lang/String;

    invoke-direct {p0, v0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->setSummary(Ljava/lang/String;Ljava/lang/String;)V

    const-string v0, "zinerom_oneui_version"

    const-string v1, "ro.build.version.oneui"

    const-string v2, ""

    invoke-direct {p0, v1, v2}, Lcom/zinerom/settings/ZineRomAboutFragment;->getProp(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v1

    invoke-direct {p0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->formatOneUi(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v1

    invoke-direct {p0, v0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->setSummary(Ljava/lang/String;Ljava/lang/String;)V

    const-string v0, "zinerom_build_number"

    sget-object v1, Landroid/os/Build;->DISPLAY:Ljava/lang/String;

    invoke-direct {p0, v0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->setSummary(Ljava/lang/String;Ljava/lang/String;)V

    const-string v0, "zinerom_security_patch"

    sget-object v1, Landroid/os/Build$VERSION;->SECURITY_PATCH:Ljava/lang/String;

    invoke-direct {p0, v0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->setSummary(Ljava/lang/String;Ljava/lang/String;)V

    const-string v0, "zinerom_kernel_version"

    const-string v1, "os.version"

    invoke-static {v1}, Ljava/lang/System;->getProperty(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v1

    if-nez v1, :kv_ok

    const-string v1, ""

    :kv_ok
    invoke-direct {p0, v0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->setSummary(Ljava/lang/String;Ljava/lang/String;)V

    const-string v0, "zinerom_kernel_name"

    invoke-direct {p0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->kernelName(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v2

    invoke-direct {p0, v0, v2}, Lcom/zinerom/settings/ZineRomAboutFragment;->setSummary(Ljava/lang/String;Ljava/lang/String;)V

    const-string v0, "zinerom_device_model"

    sget-object v1, Landroid/os/Build;->MODEL:Ljava/lang/String;

    invoke-direct {p0, v0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->setSummary(Ljava/lang/String;Ljava/lang/String;)V

    invoke-direct {p0}, Lcom/zinerom/settings/ZineRomAboutFragment;->updatePowerModeSummaries()V

    return-void
.end method

.method private openUrl(Ljava/lang/String;)V
    .locals 2

    new-instance v0, Landroid/content/Intent;

    const-string v1, "android.intent.action.VIEW"

    invoke-static {p1}, Landroid/net/Uri;->parse(Ljava/lang/String;)Landroid/net/Uri;

    move-result-object p1

    invoke-direct {v0, v1, p1}, Landroid/content/Intent;-><init>(Ljava/lang/String;Landroid/net/Uri;)V

    invoke-virtual {p0}, Lcom/zinerom/settings/ZineRomAboutFragment;->getActivity()Landroidx/fragment/app/FragmentActivity;

    move-result-object p1

    invoke-virtual {p1, v0}, Landroid/app/Activity;->startActivity(Landroid/content/Intent;)V

    return-void
.end method

.method public onPreferenceTreeClick(Landroidx/preference/Preference;)Z
    .locals 4

    invoke-virtual {p1}, Landroidx/preference/Preference;->getKey()Ljava/lang/String;

    move-result-object v0

    if-nez v0, :key_ok

    invoke-super {p0, p1}, Lcom/android/settings/SettingsPreferenceFragment;->onPreferenceTreeClick(Landroidx/preference/Preference;)Z

    move-result v0

    return v0

    :key_ok
    const-string v1, "zinerom_power_performance"

    invoke-virtual {v0, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v2

    if-eqz v2, :not_perf

    const-string v1, "performance"

    invoke-direct {p0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->setPowerMode(Ljava/lang/String;)V

    const/4 v0, 0x1

    return v0

    :not_perf
    const-string v1, "zinerom_power_balanced"

    invoke-virtual {v0, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v2

    if-eqz v2, :not_balanced

    const-string v1, "balanced"

    invoke-direct {p0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->setPowerMode(Ljava/lang/String;)V

    const/4 v0, 0x1

    return v0

    :not_balanced
    const-string v1, "zinerom_power_battery"

    invoke-virtual {v0, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v2

    if-eqz v2, :not_battery

    const-string v1, "battery"

    invoke-direct {p0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->setPowerMode(Ljava/lang/String;)V

    const/4 v0, 0x1

    return v0

    :not_battery
    const-string v1, "zinerom_support_group"

    invoke-virtual {v0, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v2

    if-eqz v2, :not_support

    const-string v1, "zinerom_support_group_url"

    invoke-direct {p0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->getStringRes(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v1

    invoke-direct {p0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->openUrl(Ljava/lang/String;)V

    const/4 v0, 0x1

    return v0

    :not_support
    const-string v1, "zinerom_telegram_group"

    invoke-virtual {v0, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v2

    if-eqz v2, :not_group

    const-string v1, "zinerom_telegram_group_url"

    invoke-direct {p0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->getStringRes(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v1

    invoke-direct {p0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->openUrl(Ljava/lang/String;)V

    const/4 v0, 0x1

    return v0

    :not_group
    const-string v1, "zinerom_updates_channel"

    invoke-virtual {v0, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v2

    if-eqz v2, :not_channel

    const-string v1, "zinerom_updates_channel_url"

    invoke-direct {p0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->getStringRes(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v1

    invoke-direct {p0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->openUrl(Ljava/lang/String;)V

    const/4 v0, 0x1

    return v0

    :not_channel
    const-string v1, "zinerom_report_bug"

    invoke-virtual {v0, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v2

    if-eqz v2, :not_bug

    const-string v1, "zinerom_report_bug_url"

    invoke-direct {p0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->getStringRes(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v1

    invoke-direct {p0, v1}, Lcom/zinerom/settings/ZineRomAboutFragment;->openUrl(Ljava/lang/String;)V

    const/4 v0, 0x1

    return v0

    :not_bug
    invoke-super {p0, p1}, Lcom/android/settings/SettingsPreferenceFragment;->onPreferenceTreeClick(Landroidx/preference/Preference;)Z

    move-result v0

    return v0
.end method
