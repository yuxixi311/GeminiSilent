# 可选解除 BaseLib 必需物品

仅适用于 GeminiSilent 工坊物品 `3856169758`（应用 `2868840`），仅可移除子项 BaseLib `3737335127`。本地清单的 `dependencies` 必须为空数组。安装在玩家电脑里的 BaseLib 保留。普通更新省略本节的回执字段和参数。

## 审核和离线预检

将下列字段放在现有 `work/builds/<RunId>/review.json` 的根对象中，与七件套及工坊元数据的散列一起复核。两个 ID 均使用字符串。审核完成后记录整个回执文件的 SHA-256。任何范围、内容或回执的变化都需要重新核对。

```json
"workshop_remove_dependency": { "item": "3856169758", "child": "3737335127" }
```

在项目根目录执行离线检查，使用审核时记录的指纹。只提供字段或只传参数都会中止。此步骤不查询真实工坊。

```powershell
.\release\steam_workshop\update_workshop.ps1 -Version 1.1.0 -RunId $RunId -ReviewSha256 $ApprovedSha256 -RemoveDependency '3737335127'
```

**只有用户明确批准发布本次内容和解除该项依赖后**，才可在同一次调用中追加 `-ConfirmUpload`。包装脚本将核对后的参数传给发布器，包括 `--confirm-upload`、`--remove-dependency 3737335127`、`--review-receipt` 和 `--review-sha256`。保留现有审核范围，不额外修改封面、标题、标签或可见性。请通过包装脚本执行完整的七文件核验。

## 判读结果

内容提交和解除依赖是两次独立操作。发布器先发起禁用缓存的子项查询，确认物品、应用和所有者。提交成功后重新读取子项集合，遇到意外变化立即停下。仅当目标仍存在时调用一次 `SteamUGC.RemoveDependency`。成功回调中的父、子 ID 和完整子项回读都必须匹配，其余子项不能增减。

| 输出或退出码 | 含义 |
| --- | --- |
| `DEPENDENCY_PREFLIGHT_FAILED`，9 | 启动内容提交前无法确认物品或子项，未提交内容。 |
| 8 | 内容提交未启动或结果未获确认，未请求解除依赖。超时后先查远端内容。 |
| `PARTIAL_SUCCESS`，10 | 内容提交已获回调，解除依赖未确认。依据 `DEPENDENCY_REMOVAL_ATTEMPT` 判断是否已发起尝试。先查物品和子项，勿盲目重复提交。 |
| `DEPENDENCY_ALREADY_ABSENT_VERIFIED` | 确认子项已不存在，未再请求删除。 |
| `DEPENDENCY_REMOVED_VERIFIED` | 确认移除目标，其余子项与预检一致。 |

幂等性仅覆盖解除依赖。再次运行完整发布命令仍会提交内容和更新日志。独立检查工坊可见性、内容版本与展位，内容回调本身无法证明这些内容已对所有人可见。

## 离线回归

`tests/WorkshopShowcase` 的 `--dependency-only` 命令检查参数、回执、身份、子项集合、回调与故障，测试项目不引用 Steamworks。另用 `tests/WorkshopShowcase/DependencyPreflight.ps1 -Content <平铺七件套目录> -Scratch <隔离目录>` 对包装脚本做离线正反例，测试只更改副本，约占一份内容包的空间。两项检查都无法证明线上依赖已经移除。
