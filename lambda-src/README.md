# Lambdaソースコード配置ガイド

## ディレクトリ構造

```
lambda-src/
├── data-processor/          # 関数名と同じディレクトリ名
│   ├── lambda_function.py   # メインハンドラー（必須）
│   ├── requirements.txt     # 依存関係（オプション）
│   ├── utils.py            # 独自モジュール（オプション）
│   └── config.json         # 設定ファイル（オプション）
├── notification-sender/
│   ├── lambda_function.py
│   ├── requirements.txt
│   └── slack_client.py
└── your-new-function/       # 新しい関数を追加する場合
    ├── lambda_function.py
    └── requirements.txt
```

## 配置方法

1. 関数名と同じ名前のディレクトリを作成
2. そのディレクトリ内に lambda_function.py を配置
3. 依存関係がある場合は requirements.txt も配置
4. terraform apply でビルド・デプロイ

## 注意事項

- ディレクトリ名は terraform.tfvars の lambda_functions[].name と一致させる
- lambda_function.py のハンドラー関数名は terraform.tfvars の handler と一致させる
- 依存関係がある場合は pip install 後のファイルも含める