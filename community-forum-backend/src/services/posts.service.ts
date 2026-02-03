import { getSupabaseAdmin } from '../config/database';
import { NotFoundError, ForbiddenError, ConflictError } from '../utils/errors';

export class PostsService {
  async createPost(userId: string, postData: any) {
    const supabase = getSupabaseAdmin();

    const slug = postData.title
      .toLowerCase()
      .replace(/[^a-z0-9]+/g, '-')
      .replace(/^-|-$/g, '');

    const { data: post, error } = await supabase
      .from('community_posts')
      .insert({
        title: postData.title,
        slug: `${slug}-${Date.now()}`,
        content: postData.content,
        category: postData.category,
        neighborhood_id: postData.neighborhood_id,
        location_name: postData.location_name,
        location_latitude: postData.location_latitude,
        location_longitude: postData.location_longitude,
        author_id: userId,
      })
      .select()
      .single();

    if (error) throw error;

    if (postData.tags && postData.tags.length > 0) {
      const tagPromises = postData.tags.map(async (tagName: string) => {
        let { data: tag } = await supabase
          .from('tags')
          .select('id')
          .eq('name', tagName)
          .single();

        if (!tag) {
          const { data: newTag } = await supabase
            .from('tags')
            .insert({ name: tagName })
            .select('id')
            .single();
          tag = newTag;
        }

        if (tag) {
          await supabase
            .from('community_post_tags')
            .insert({ post_id: post.id, tag_id: tag.id });
        }
      });

      await Promise.all(tagPromises);
    }

    if (postData.images && postData.images.length > 0) {
      const imageInserts = postData.images.map((url: string, index: number) => ({
        post_id: post.id,
        image_url: url,
        display_order: index + 1,
      }));

      await supabase.from('community_post_images').insert(imageInserts);
    }

    if (postData.attachments && postData.attachments.length > 0) {
      const attachmentInserts = postData.attachments.map((att: any) => ({
        post_id: post.id,
        file_url: att.url,
        file_name: att.name,
        file_size: att.size,
        file_type: att.type,
      }));

      await supabase.from('community_post_attachments').insert(attachmentInserts);
    }

    await supabase.from('post_followers').insert({
      post_id: post.id,
      user_id: userId,
    });

    return this.getPostById(post.id, userId);
  }

  async getPosts(filters: any, userId?: string) {
    const supabase = getSupabaseAdmin();
    const page = filters.page || 1;
    const limit = filters.limit || 20;
    const offset = (page - 1) * limit;

    let query = supabase
      .from('community_posts')
      .select(`*`, { count: 'exact' })
      .is('deleted_at', null);

    if (filters.category) {
      query = query.eq('category', filters.category);
    }

    if (filters.neighborhood_id) {
      query = query.eq('neighborhood_id', filters.neighborhood_id);
    }

    if (filters.has_solution !== undefined) {
      if (filters.has_solution) {
        query = query.not('solution_comment_id', 'is', null);
      } else {
        query = query.is('solution_comment_id', null);
      }
    }

    if (filters.search) {
      query = query.or(`title.ilike.%${filters.search}%,content.ilike.%${filters.search}%`);
    }

    const { data: posts, error, count } = await query
      .order(filters.sort_by || 'created_at', { ascending: filters.sort_order === 'asc' })
      .range(offset, offset + limit - 1);

    if (error) throw error;

    return {
      posts: posts || [],
      pagination: {
        page,
        limit,
        total: count || 0,
      },
    };
  }

  async getPostById(postId: string, userId?: string) {
    const supabase = getSupabaseAdmin();

    const { data: post, error } = await supabase
      .from('community_posts')
      .select(`
        *,
        images:community_post_images(id, image_url, display_order),
        attachments:community_post_attachments(id, file_url, file_name, file_size, file_type),
        tags:community_post_tags(tag:tags(id, name))
      `)
      .eq('id', postId)
      .is('deleted_at', null)
      .single();

    if (error || !post) {
      throw new NotFoundError('Post');
    }

    await supabase
      .from('community_posts')
      .update({ view_count: (post.view_count || 0) + 1 })
      .eq('id', postId);

    if (userId) {
      const { data: following } = await supabase
        .from('post_followers')
        .select('id')
        .eq('post_id', postId)
        .eq('user_id', userId)
        .single();

      post.user_following = !!following;

      const { data: reaction } = await supabase
        .from('post_reactions')
        .select('reaction_type')
        .eq('post_id', postId)
        .eq('user_id', userId)
        .single();

      post.user_reaction = reaction?.reaction_type || null;
    }

    return post;
  }

  async updatePost(postId: string, userId: string, userRole: string, updateData: any) {
    const supabase = getSupabaseAdmin();

    const { data: post } = await supabase
      .from('community_posts')
      .select('author_id')
      .eq('id', postId)
      .single();

    if (!post) {
      throw new NotFoundError('Post');
    }

    if (post.author_id !== userId && userRole !== 'ADMIN') {
      throw new ForbiddenError('You can only update your own posts');
    }

    const { data: updatedPost, error } = await supabase
      .from('community_posts')
      .update(updateData)
      .eq('id', postId)
      .select()
      .single();

    if (error) throw error;

    return this.getPostById(postId, userId);
  }

  async deletePost(postId: string, userId: string, userRole: string) {
    const supabase = getSupabaseAdmin();

    const { data: post } = await supabase
      .from('community_posts')
      .select('author_id')
      .eq('id', postId)
      .single();

    if (!post) {
      throw new NotFoundError('Post');
    }

    if (post.author_id !== userId && userRole !== 'ADMIN') {
      throw new ForbiddenError('You can only delete your own posts');
    }

    const { error } = await supabase
      .from('community_posts')
      .update({ deleted_at: new Date().toISOString() })
      .eq('id', postId);

    if (error) throw error;

    return { message: 'Post deleted successfully' };
  }

  async getComments(postId: string, userId?: string) {
    const supabase = getSupabaseAdmin();

    const { data: comments, error } = await supabase
      .from('community_post_comments')
      .select(`*`)
      .eq('post_id', postId)
      .is('deleted_at', null)
      .order('created_at', { ascending: true });

    if (error) throw error;

    const commentsWithReactions = await Promise.all((comments || []).map(async (comment) => {
      if (userId) {
        const { data: reaction } = await supabase
          .from('comment_reactions')
          .select('reaction_type')
          .eq('comment_id', comment.id)
          .eq('user_id', userId)
          .single();

        comment.user_reaction = reaction?.reaction_type || null;
      }
      return comment;
    }));

    return this.buildCommentTree(commentsWithReactions);
  }

  private buildCommentTree(comments: any[]): any[] {
    const commentMap = new Map();
    const rootComments: any[] = [];

    comments.forEach(comment => {
      comment.replies = [];
      commentMap.set(comment.id, comment);
    });

    comments.forEach(comment => {
      if (comment.parent_comment_id) {
        const parent = commentMap.get(comment.parent_comment_id);
        if (parent) {
          parent.replies.push(comment);
        }
      } else {
        rootComments.push(comment);
      }
    });

    return rootComments;
  }

  async addComment(postId: string, userId: string, commentData: any) {
    const supabase = getSupabaseAdmin();

    const { data: post } = await supabase
      .from('community_posts')
      .select('id')
      .eq('id', postId)
      .single();

    if (!post) {
      throw new NotFoundError('Post');
    }

    if (commentData.parent_comment_id) {
      const { data: parentComment } = await supabase
        .from('community_post_comments')
        .select('nesting_level')
        .eq('id', commentData.parent_comment_id)
        .single();

      if (!parentComment) {
        throw new NotFoundError('Parent comment');
      }

      if (parentComment.nesting_level >= 5) {
        throw new ConflictError('Maximum nesting level reached');
      }

      commentData.nesting_level = parentComment.nesting_level + 1;
    } else {
      commentData.nesting_level = 1;
    }

    const { data: comment, error } = await supabase
      .from('community_post_comments')
      .insert({
        post_id: postId,
        user_id: userId,
        content: commentData.content,
        parent_comment_id: commentData.parent_comment_id,
        nesting_level: commentData.nesting_level,
      })
      .select()
      .single();

    if (error) throw error;

    const { data: following } = await supabase
      .from('post_followers')
      .select('id')
      .eq('post_id', postId)
      .eq('user_id', userId)
      .single();

    if (!following) {
      await supabase.from('post_followers').insert({
        post_id: postId,
        user_id: userId,
      });
    }

    return comment;
  }

  async reactToPost(postId: string, userId: string, reactionType: string) {
    const supabase = getSupabaseAdmin();

    const { data: existing } = await supabase
      .from('post_reactions')
      .select('id, reaction_type')
      .eq('post_id', postId)
      .eq('user_id', userId)
      .single();

    if (existing) {
      if (existing.reaction_type === reactionType) {
        await supabase
          .from('post_reactions')
          .delete()
          .eq('id', existing.id);

        return { message: 'Reaction removed' };
      } else {
        await supabase
          .from('post_reactions')
          .update({ reaction_type: reactionType })
          .eq('id', existing.id);

        return { message: 'Reaction updated', reaction_type: reactionType };
      }
    }

    const { error } = await supabase
      .from('post_reactions')
      .insert({
        post_id: postId,
        user_id: userId,
        reaction_type: reactionType,
      });

    if (error) throw error;

    return { message: 'Reaction added', reaction_type: reactionType };
  }

  async reactToComment(commentId: string, userId: string, reactionType: string) {
    const supabase = getSupabaseAdmin();

    const { data: existing } = await supabase
      .from('comment_reactions')
      .select('id, reaction_type')
      .eq('comment_id', commentId)
      .eq('user_id', userId)
      .single();

    if (existing) {
      if (existing.reaction_type === reactionType) {
        await supabase
          .from('comment_reactions')
          .delete()
          .eq('id', existing.id);

        return { message: 'Reaction removed' };
      } else {
        await supabase
          .from('comment_reactions')
          .update({ reaction_type: reactionType })
          .eq('id', existing.id);

        return { message: 'Reaction updated', reaction_type: reactionType };
      }
    }

    const { error } = await supabase
      .from('comment_reactions')
      .insert({
        comment_id: commentId,
        user_id: userId,
        reaction_type: reactionType,
      });

    if (error) throw error;

    return { message: 'Reaction added', reaction_type: reactionType };
  }

  async followPost(postId: string, userId: string) {
    const supabase = getSupabaseAdmin();

    const { data: existing } = await supabase
      .from('post_followers')
      .select('id')
      .eq('post_id', postId)
      .eq('user_id', userId)
      .single();

    if (existing) {
      throw new ConflictError('Already following this post');
    }

    const { error } = await supabase
      .from('post_followers')
      .insert({ post_id: postId, user_id: userId });

    if (error) throw error;

    return { message: 'Now following post' };
  }

  async unfollowPost(postId: string, userId: string) {
    const supabase = getSupabaseAdmin();

    const { error } = await supabase
      .from('post_followers')
      .delete()
      .eq('post_id', postId)
      .eq('user_id', userId);

    if (error) throw error;

    return { message: 'Unfollowed post' };
  }

  async markSolution(commentId: string, userId: string) {
    const supabase = getSupabaseAdmin();

    const { data: comment } = await supabase
      .from('community_post_comments')
      .select('post_id')
      .eq('id', commentId)
      .single();

    if (!comment) {
      throw new NotFoundError('Comment');
    }

    const { data: post } = await supabase
      .from('community_posts')
      .select('author_id, category')
      .eq('id', comment.post_id)
      .single();

    if (!post) {
      throw new NotFoundError('Post');
    }

    if (post.author_id !== userId) {
      throw new ForbiddenError('Only the post author can mark a solution');
    }

    if (post.category !== 'QUESTION') {
      throw new ConflictError('Only questions can have solutions');
    }

    const { error } = await supabase
      .from('community_posts')
      .update({
        solution_comment_id: commentId,
        solved_at: new Date().toISOString(),
      })
      .eq('id', comment.post_id);

    if (error) throw error;

    return { message: 'Comment marked as solution' };
  }

  async pinPost(postId: string, userId: string) {
    const supabase = getSupabaseAdmin();

    const { error } = await supabase
      .from('community_posts')
      .update({
        is_pinned: true,
        pinned_by_admin_id: userId,
        pinned_at: new Date().toISOString(),
      })
      .eq('id', postId);

    if (error) throw error;

    return { message: 'Post pinned successfully' };
  }
}
