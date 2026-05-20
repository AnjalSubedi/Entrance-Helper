import { Module, Global } from '@nestjs/common';
import { NotificationsController } from './notifications.controller';
import { NotificationsService } from './notifications.service';
import { NotificationsCronService } from './notifications-cron.service';

@Global() // Make globally available so Exam module or wallet module can inject it directly
@Module({
  controllers: [NotificationsController],
  providers: [NotificationsService, NotificationsCronService],
  exports: [NotificationsService, NotificationsCronService],
})
export class NotificationsModule {}
