import json
import logging

# サンプル: 通知送信Lambda関数
# このファイルは別の開発者が実装する

logger = logging.getLogger()
logger.setLevel(logging.INFO)

def lambda_handler(event, context):
    """
    通知送信用Lambda関数
    別の開発者が実装予定
    """
    logger.info("Notification sender function started")
    
    try:
        # ここに実際の通知送信ロジックを実装
        message = event.get('message', 'No message provided')
        recipient = event.get('recipient', 'default@example.com')
        
        # 例: 通知送信処理
        notification_result = {
            'message': message,
            'recipient': recipient,
            'sent_at': context.aws_request_id,
            'status': 'sent'
        }
        
        logger.info(f"Notification sent successfully: {notification_result}")
        
        return {
            'statusCode': 200,
            'body': notification_result
        }
        
    except Exception as e:
        logger.error(f"Error sending notification: {str(e)}")
        return {
            'statusCode': 500,
            'error': str(e)
        }