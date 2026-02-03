# Contributing to Community Forum

Thank you for your interest in contributing to the Community Forum project! This document provides guidelines and instructions for contributing.

## 🌟 Code of Conduct

- Be respectful and inclusive
- Welcome newcomers and encourage diverse perspectives
- Focus on constructive feedback
- Assume good intentions

## 🚀 Getting Started

### 1. Fork and Clone

```bash
# Fork the repository on GitHub, then clone your fork
git clone https://github.com/YOUR_USERNAME/community-forum-monorepo.git
cd community-forum-monorepo

# Add upstream remote
git remote add upstream https://github.com/ORIGINAL_OWNER/community-forum-monorepo.git
```

### 2. Set Up Development Environment

```bash
# Install dependencies
npm install

# Set up environment variables
cp community-forum-frontend/.env.example community-forum-frontend/.env.local
cp community-forum-backend/.env.example community-forum-backend/.env

# Edit the .env files with your configuration
```

### 3. Create a Branch

```bash
# Update your main branch
git checkout main
git pull upstream main

# Create a feature branch
git checkout -b feature/your-feature-name
# or
git checkout -b fix/issue-description
```

## 📝 Development Workflow

### Running the Applications

```bash
# Run both frontend and backend simultaneously (recommended)
npm run dev

# Or run individually in separate terminals
npm run dev:frontend  # Frontend only (port 3002)
npm run dev:backend   # Backend only (port 3001)
```

**Note**: `npm run dev` runs both apps together with color-coded output (cyan for frontend, magenta for backend).

### Making Changes

1. **Write Clean Code**
   - Follow existing code style and patterns
   - Use TypeScript types properly
   - Add comments for complex logic
   - Keep functions small and focused

2. **Test Your Changes**
   - Test locally before committing
   - Verify both frontend and backend work together
   - Check for console errors
   - Test on different screen sizes (for frontend)

3. **Commit Guidelines**

Use conventional commit messages:

```
type(scope): subject

body (optional)

footer (optional)
```

**Types:**
- `feat`: New feature
- `fix`: Bug fix
- `docs`: Documentation changes
- `style`: Code style changes (formatting, etc.)
- `refactor`: Code refactoring
- `test`: Adding or updating tests
- `chore`: Maintenance tasks

**Examples:**
```bash
git commit -m "feat(auth): add password reset functionality"
git commit -m "fix(threads): resolve pagination issue on mobile"
git commit -m "docs(readme): update deployment instructions"
```

## 🏗️ Project Structure Guidelines

### Frontend (`community-forum-frontend/`)

```
app/                    # Next.js app router pages
├── (routes)/          # Route groups
components/            # Reusable React components
├── ui/               # UI primitives (shadcn/ui)
├── layout/           # Layout components
lib/                   # Utilities and helpers
├── api.ts            # API client
├── auth.ts           # Authentication utilities
types/                 # TypeScript type definitions
```

**Component Guidelines:**
- Use functional components with hooks
- Keep components small and single-purpose
- Use TypeScript interfaces for props
- Export named components
- Co-locate component-specific types

**Example Component:**
```typescript
interface UserCardProps {
  userId: string;
  name: string;
  avatar?: string;
}

export function UserCard({ userId, name, avatar }: UserCardProps) {
  // Component logic
  return (
    // JSX
  );
}
```

### Backend (`community-forum-backend/`)

```
src/
├── controllers/       # Request handlers
├── services/         # Business logic
├── routes/           # API routes
├── middleware/       # Express middleware
├── validators/       # Request validation (Zod)
├── utils/            # Utility functions
└── types/            # TypeScript types
```

**API Guidelines:**
- Use RESTful conventions
- Return consistent response formats
- Handle errors properly
- Validate all inputs
- Document endpoints with Swagger comments

**Example Controller:**
```typescript
export async function getThreadById(
  req: Request,
  res: Response,
  next: NextFunction
): Promise<void> {
  try {
    const { id } = req.params;
    const thread = await threadService.getById(id);
    
    if (!thread) {
      throw new NotFoundError('Thread not found');
    }
    
    res.json(successResponse(thread));
  } catch (error) {
    next(error);
  }
}
```

## 🧪 Testing

While formal tests aren't currently set up, please:

1. **Manually test your changes**
   - Test happy path
   - Test error cases
   - Test edge cases

2. **Verify API endpoints**
   - Use Swagger docs or Postman
   - Check response formats
   - Verify status codes

3. **Check browser console**
   - No errors or warnings
   - Network requests succeed

## 🎨 Style Guidelines

### TypeScript

- Use explicit types, avoid `any`
- Prefer interfaces over types for objects
- Use enums for fixed sets of values
- Document complex types

### React/Next.js

- Use functional components
- Prefer hooks over class components
- Use `async/await` over promises
- Memoize expensive computations

### CSS/Tailwind

- Use Tailwind utility classes
- Keep consistent spacing (use theme values)
- Mobile-first responsive design
- Use semantic color names

### Naming Conventions

- **Files**: kebab-case (`user-profile.tsx`)
- **Components**: PascalCase (`UserProfile`)
- **Functions**: camelCase (`getUserProfile`)
- **Constants**: UPPER_SNAKE_CASE (`MAX_FILE_SIZE`)
- **Interfaces/Types**: PascalCase (`UserProfile`)

## 📦 Pull Request Process

### 1. Prepare Your PR

```bash
# Make sure your branch is up to date
git checkout main
git pull upstream main
git checkout your-branch
git rebase main

# Push your changes
git push origin your-branch
```

### 2. Create Pull Request

1. Go to GitHub and create a new pull request
2. Fill out the PR template
3. Link related issues (if any)
4. Request review from maintainers

### 3. PR Requirements

Your PR should:
- [ ] Have a clear, descriptive title
- [ ] Include a description of changes
- [ ] Reference related issues
- [ ] Have commits with good messages
- [ ] Not have merge conflicts
- [ ] Be focused on a single concern

### 4. PR Template

```markdown
## Description
Brief description of what this PR does

## Type of Change
- [ ] Bug fix
- [ ] New feature
- [ ] Breaking change
- [ ] Documentation update

## Changes Made
- Change 1
- Change 2
- Change 3

## Testing Done
Describe how you tested your changes

## Screenshots (if applicable)
Add screenshots for UI changes

## Related Issues
Closes #123
```

### 5. Review Process

- Maintainers will review your PR
- Address feedback and comments
- Push updates to the same branch
- Once approved, maintainers will merge

## 🐛 Bug Reports

### Before Submitting

1. Check existing issues
2. Try to reproduce on latest version
3. Check if it's a known issue

### Submit a Bug Report

Include:
- **Description**: Clear description of the bug
- **Steps to Reproduce**: Detailed steps
- **Expected Behavior**: What should happen
- **Actual Behavior**: What actually happens
- **Environment**: OS, browser, Node version
- **Screenshots**: If applicable
- **Error Messages**: Console errors or logs

## 💡 Feature Requests

### Before Submitting

1. Check if feature already exists
2. Check existing feature requests
3. Consider if it fits project scope

### Submit a Feature Request

Include:
- **Problem**: What problem does it solve?
- **Solution**: How should it work?
- **Alternatives**: Other solutions considered
- **Use Cases**: Real-world examples
- **Priority**: How important is it?

## 📚 Documentation

### When to Update Documentation

- Adding new features
- Changing existing functionality
- Adding new configuration options
- Updating deployment process

### Documentation Files

- `README.md`: Overview and quick start
- `DEPLOYMENT.md`: Deployment instructions
- `CONTRIBUTING.md`: This file
- Code comments: For complex logic

## 🔍 Code Review Guidelines

### For Reviewers

- Be kind and constructive
- Explain why changes are needed
- Approve when ready, request changes when needed
- Focus on code quality and functionality

### For Contributors

- Don't take feedback personally
- Ask questions if unclear
- Make requested changes promptly
- Thank reviewers for their time

## 🎯 Areas to Contribute

### Good First Issues

- Documentation improvements
- UI/UX enhancements
- Bug fixes
- Adding tests
- Code cleanup

### Needed Features

- Search functionality improvements
- Real-time notifications
- Enhanced moderation tools
- Mobile responsiveness
- Accessibility improvements

### Technical Debt

- Add comprehensive testing
- Improve error handling
- Optimize database queries
- Add monitoring and logging
- Improve TypeScript types

## 📞 Getting Help

- **Documentation**: Check README and docs
- **Issues**: Search existing issues
- **Discussions**: Use GitHub Discussions
- **Questions**: Open an issue with `question` label

## 🙏 Recognition

Contributors will be:
- Listed in the project README
- Credited in release notes
- Part of the community

## 📄 License

By contributing, you agree that your contributions will be licensed under the same license as the project (ISC License).

---

Thank you for contributing to Community Forum! 🎉
