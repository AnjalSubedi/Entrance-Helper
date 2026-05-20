import { Controller, Get, Query, Param } from '@nestjs/common';
import { ResourcesService } from './resources.service';
import { Public } from '../auth/public.decorator';

@Controller('resources')
export class ResourcesController {
  constructor(private readonly resourcesService: ResourcesService) {}

  @Public() // Bypasses JWT auth guard
  @Get()
  async getResources(
    @Query('examType') examType?: string,
    @Query('subject') subject?: string,
    @Query('type') type?: string,
    @Query('year') year?: string,
    @Query('search') search?: string,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    const pageNum = parseInt(page || '1', 10);
    const limitNum = parseInt(limit || '10', 10);
    return this.resourcesService.getResources(
      examType,
      subject,
      type,
      year,
      search,
      pageNum,
      limitNum,
    );
  }

  @Public() // Bypasses JWT auth guard
  @Get(':id')
  async getResourceById(@Param('id') id: string) {
    return this.resourcesService.getResourceById(id);
  }
}
