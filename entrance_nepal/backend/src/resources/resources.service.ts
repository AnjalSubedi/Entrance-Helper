import { Injectable, NotFoundException, BadRequestException } from '@nestjs/common';
import { SupabaseService } from '../database/supabase.service';

@Injectable()
export class ResourcesService {
  constructor(private readonly supabaseService: SupabaseService) {}

  private getClient() {
    return this.supabaseService.getClient();
  }

  async getResources(
    examType?: string,
    subject?: string,
    type?: string,
    year?: string,
    search?: string,
    page = 1,
    limit = 10,
  ) {
    const from = (page - 1) * limit;
    const to = from + limit - 1;

    let query = this.getClient()
      .from('resources')
      .select('*', { count: 'exact' });

    if (examType && examType !== 'ALL') {
      query = query.eq('exam_type', examType);
    }
    if (subject && subject !== 'ALL') {
      query = query.eq('subject', subject);
    }
    if (type && type !== 'ALL') {
      query = query.eq('type', type);
    }
    if (year) {
      const yearNum = parseInt(year, 10);
      if (!isNaN(yearNum)) {
        query = query.eq('year', yearNum);
      }
    }
    if (search) {
      query = query.ilike('title', `%${search}%`);
    }

    const { data: resources, error, count } = await query
      .order('created_at', { ascending: false })
      .range(from, to);

    if (error) {
      throw new BadRequestException('Failed to fetch learning resources');
    }

    return {
      resources: resources || [],
      total: count || 0,
      page,
      limit,
    };
  }

  async getResourceById(id: string) {
    const { data: resource, error } = await this.getClient()
      .from('resources')
      .select('*')
      .eq('id', id)
      .maybeSingle();

    if (error || !resource) {
      throw new NotFoundException('Learning resource not found');
    }

    return resource;
  }
}
