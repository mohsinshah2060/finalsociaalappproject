import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: "https://mqxcskzrxhlbffpwshyp.supabase.co",
    anonKey:
        "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im1xeGNza3pyeGhsYmZmcHdzaHlwIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTcyOTI1NTIsImV4cCI6MjA3Mjg2ODU1Mn0.H4Qls31OYSdH-eQJDqPinLJEsjBwR1TFELmeqiC62jc", // Replace
  );

  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'LU 61(A) Social App',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: AuthGate(),
    );
  }
}

//*********1.AuthGate()*************//
class AuthGate extends StatefulWidget {
  @override
  _AuthGateState createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  @override
  void initState() {
    super.initState();
    Supabase.instance.client.auth.onAuthStateChange.listen((_) {
      setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    return user == null ? LoginPage() : HomePage();
  }
}

//*************** 2.LOGIN PAGE ***************//
class LoginPage extends StatefulWidget {
  @override
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;

  Future<void> _login() async {
    setState(() => _loading = true);
    final res = await Supabase.instance.client.auth.signInWithPassword(
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (res.user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.error?.message ?? 'Login failed')),
      );
    }
    setState(() => _loading = false);
  }

  Future<void> _signup() async {
    setState(() => _loading = true);
    final res = await Supabase.instance.client.auth.signUp(
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (res.user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.error?.message ?? 'Sign up failed')),
      );
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Sign up successful!")));
    }
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Social App Login / Sign Up")),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextField(
              controller: _emailController,
              decoration: InputDecoration(labelText: "Email"),
            ),
            TextField(
              controller: _passwordController,
              decoration: InputDecoration(labelText: "Password"),
              obscureText: true,
            ),
            SizedBox(height: 20),
            _loading
                ? CircularProgressIndicator()
                : Column(
                    children: [
                      ElevatedButton(onPressed: _login, child: Text("Login")),
                      TextButton(onPressed: _signup, child: Text("Sign Up")),
                    ],
                  ),
          ],
        ),
      ),
    );
  }
}

extension on AuthResponse {
  get error => null;
}

//================ 3.POST MODEL /Database table =================//
class Post {
  final int id;
  final String userId;
  final String? imageUrl;
  final String? caption;
  final DateTime createdAt;

  Post({
    required this.id,
    required this.userId,
    this.imageUrl,
    this.caption,
    required this.createdAt,
  });

  factory Post.fromMap(Map<String, dynamic> map) {
    return Post(
      id: map['id'],
      userId: map['user_id'],
      imageUrl: map['image_url'],
      caption: map['caption'],
      createdAt: DateTime.parse(map['created_at']),
    );
  }
}

//================4.HOME PAGE =================//
class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Post> posts = [];
  List<Post> filteredPosts = [];
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadPosts();
    _searchController.addListener(_searchPosts);
  }

  Future<void> _loadPosts() async {
    final res = await Supabase.instance.client
        .from('posts')
        .select()
        .order('created_at', ascending: false);
    final data = res as List<dynamic>;
    setState(() {
      posts = data.map((e) => Post.fromMap(e as Map<String, dynamic>)).toList();
      filteredPosts = posts;
    });
  }

  void _searchPosts() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      filteredPosts = posts
          .where((p) => p.caption?.toLowerCase().contains(query) ?? false)
          .toList();
    });
  }

  Future<int> _getCommentCount(int postId) async {
    final res = await Supabase.instance.client
        .from('comments')
        .select('*')
        .eq('post_id', postId)
        .count(CountOption.exact)
        .execute();
    return res.count ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser!;
    final userId = user.id;

    return Scaffold(
      appBar: AppBar(
        title: Text("Home"),
        actions: [
          IconButton(
            icon: Icon(Icons.person),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ProfilePage(userId: userId)),
              );
            },
          ),
          IconButton(
            icon: Icon(Icons.logout),
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: EdgeInsets.all(8),
            alignment: Alignment.centerLeft,
            child: Text("Logged in as: ${user.email}"),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search posts...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadPosts,
              child: ListView.builder(
                padding: EdgeInsets.all(8),
                itemCount: filteredPosts.length,
                itemBuilder: (_, index) {
                  final post = filteredPosts[index];
                  return FutureBuilder<int>(
                    future: _getCommentCount(post.id),
                    builder: (context, snapshot) {
                      final commentCount = snapshot.data ?? 0;
                      return PostWidget(
                        post: post,
                        commentCount: commentCount,
                        onDelete: post.userId == userId
                            ? () async {
                                await Supabase.instance.client
                                    .from('posts')
                                    .delete()
                                    .eq('id', post.id);
                                _loadPosts();
                              }
                            : null,
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        child: Icon(Icons.add),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => AddPostPage()),
          ).then((_) => _loadPosts());
        },
      ),
    );
  }
}

extension
    on
        ResponsePostgrestBuilder<
          PostgrestResponse<PostgrestList>,
          PostgrestList,
          PostgrestList
        > {
  Future execute() {
    throw UnimplementedError('execute() extension is not implemented.');
  }
}

extension on PostgrestFilterBuilder<PostgrestList> {
  // ignore: unused_element
  Future execute() {
    throw UnimplementedError('execute() extension is not implemented.');
  }
}

//***************** 5.POST WIDGET ***************//

class PostWidget extends StatelessWidget {
  final Post post;
  final int commentCount;
  final Future<void> Function()? onDelete;
  // New parameter for the edit functionality
  final Future<void> Function()? onEdit;

  const PostWidget({
    super.key,
    required this.post,
    required this.commentCount,
    this.onDelete,
    // Add the new parameter to the constructor
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (post.imageUrl != null && post.imageUrl!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Image.network(post.imageUrl!),
              ),
            if (post.caption != null && post.caption!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Text(post.caption!, style: TextStyle(fontSize: 16)),
              ),
            Row(
              children: [
                LikeButtonWidget(postId: post.id),
                SizedBox(width: 8),
                IconButton(
                  icon: Icon(Icons.comment),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CommentPage(postId: post.id),
                      ),
                    );
                  },
                ),
                Text('$commentCount'),
                Spacer(),
                // Add the edit button, shown only if `onEdit` is not null
                if (onEdit != null)
                  IconButton(
                    icon: Icon(Icons.edit, color: Colors.blue),
                    onPressed: onEdit,
                  ),
                if (onDelete != null)
                  IconButton(
                    icon: Icon(Icons.delete, color: Colors.red),
                    onPressed: onDelete,
                  ),
              ],
            ),
            Text(
              'Posted at: ${post.createdAt.toLocal()}',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

//***************** 6.PROFILE PAGE *****************//
class ProfilePage extends StatefulWidget {
  final String userId;
  ProfilePage({required this.userId});

  @override
  _ProfilePageState createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  String? avatarUrl;
  String? username;
  List<Post> userPosts = [];
  File? _newAvatar;
  final _usernameController = TextEditingController();
  bool _updating = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _loadUserPosts();
  }

  Future<void> _loadProfile() async {
    final res = await Supabase.instance.client
        .from('profiles')
        .select()
        .eq('id', widget.userId)
        .maybeSingle()
        .execute();
    final data = res.data;
    setState(() {
      avatarUrl = data?['avatar_url'];
      username = data?['username'] ?? 'User';
      _usernameController.text = username ?? '';
    });
  }

  Future<void> _loadUserPosts() async {
    final res = await Supabase.instance.client
        .from('posts')
        .select()
        .eq('user_id', widget.userId)
        .order('created_at', ascending: false)
        .execute();
    final data = res.data as List<dynamic>;
    setState(() {
      userPosts = data
          .map((e) => Post.fromMap(e as Map<String, dynamic>))
          .toList();
    });
  }

  Future<void> _pickAvatar() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) setState(() => _newAvatar = File(picked.path));
  }

  Future<void> _uploadAvatar() async {
    if (_newAvatar == null) return;
    setState(() => _updating = true);
    final fileName = 'avatars/${widget.userId}.jpg';
    await Supabase.instance.client.storage
        .from('public')
        .upload(
          fileName,
          _newAvatar!,
          fileOptions: const FileOptions(upsert: true),
        );
    final url = Supabase.instance.client.storage
        .from('public')
        .getPublicUrl(fileName)
        .data;
    await Supabase.instance.client
        .from('profiles')
        .update({'avatar_url': url})
        .eq('id', widget.userId)
        .execute();
    setState(() {
      avatarUrl = url;
      _newAvatar = null;
      _updating = false;
    });
  }

  Future<void> _updateUsername() async {
    if (_usernameController.text.trim().isEmpty) return;
    setState(() => _updating = true);
    await Supabase.instance.client
        .from('profiles')
        .update({'username': _usernameController.text.trim()})
        .eq('id', widget.userId)
        .execute();
    setState(() {
      username = _usernameController.text.trim();
      _updating = false;
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Username updated!')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(username ?? 'Profile')),
      body: RefreshIndicator(
        onRefresh: () async {
          await _loadProfile();
          await _loadUserPosts();
        },
        child: SingleChildScrollView(
          physics: AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              SizedBox(height: 20),
              Stack(
                alignment: Alignment.bottomRight,
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundImage: _newAvatar != null
                        ? FileImage(_newAvatar!)
                        : (avatarUrl != null ? NetworkImage(avatarUrl!) : null)
                              as ImageProvider?,
                    child: avatarUrl == null && _newAvatar == null
                        ? Icon(Icons.person, size: 50)
                        : null,
                  ),
                  IconButton(
                    icon: Icon(Icons.camera_alt),
                    onPressed: () async {
                      await _pickAvatar();
                      if (_newAvatar != null) await _uploadAvatar();
                    },
                  ),
                ],
              ),
              SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 50),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _usernameController,
                        decoration: InputDecoration(
                          labelText: "Username",
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.save),
                      onPressed: _updating ? null : _updateUsername,
                    ),
                  ],
                ),
              ),
              SizedBox(height: 20),
              Divider(),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text("Your Posts", style: TextStyle(fontSize: 18)),
              ),
              userPosts.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Text("No posts yet"),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: NeverScrollableScrollPhysics(),
                      itemCount: userPosts.length,
                      itemBuilder: (_, index) {
                        final post = userPosts[index];
                        return PostWidget(
                          post: post,
                          commentCount: 0,
                          onDelete: () async {
                            await Supabase.instance.client
                                .from('posts')
                                .delete()
                                .eq('id', post.id);
                            _loadUserPosts();
                          },
                        );
                      },
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

extension on PostgrestTransformBuilder<PostgrestList> {
  Future execute() {
    throw UnimplementedError('execute() extension is not implemented.');
  }
}

extension on String {
  get data => null;
}

extension on PostgrestTransformBuilder<PostgrestMap?> {
  Future execute() {
    throw UnimplementedError('execute() extension is not implemented.');
  }
}

extension on PostgrestFilterBuilder {
  Future<void> execute() async {}
}

//******************** 7.ADD POST PAGE ************************//
class AddPostPage extends StatefulWidget {
  @override
  _AddPostPageState createState() => _AddPostPageState();
}

class _AddPostPageState extends State<AddPostPage> {
  final _captionController = TextEditingController();
  File? _image;

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) setState(() => _image = File(picked.path));
  }

  Future<void> _submitPost() async {
    String? imageUrl;
    if (_image != null) {
      final fileName = DateTime.now().toIso8601String();
      final path = 'posts/$fileName.jpg';
      await Supabase.instance.client.storage
          .from('public')
          .upload(path, _image!);
      imageUrl = Supabase.instance.client.storage
          .from('public')
          .getPublicUrl(path);
    }
    final userId = Supabase.instance.client.auth.currentUser!.id;
    await Supabase.instance.client.from('posts').insert({
      'user_id': userId,
      'caption': _captionController.text,
      'image_url': imageUrl,
    });
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Add Post")),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _captionController,
              decoration: InputDecoration(labelText: "Caption"),
            ),
            SizedBox(height: 10),
            _image != null ? Image.file(_image!, height: 150) : Container(),
            Row(
              children: [
                IconButton(icon: Icon(Icons.image), onPressed: _pickImage),
                Spacer(),
                ElevatedButton(onPressed: _submitPost, child: Text("Post")),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ********************** 8.LIKE BUTTON **********************//
class LikeButtonWidget extends StatefulWidget {
  final int postId;
  LikeButtonWidget({required this.postId});

  @override
  _LikeButtonWidgetState createState() => _LikeButtonWidgetState();
}

class _LikeButtonWidgetState extends State<LikeButtonWidget> {
  bool liked = false;
  int likeCount = 0;

  @override
  void initState() {
    super.initState();
    _loadLikes();
  }

  Future<void> _loadLikes() async {
    final userId = Supabase.instance.client.auth.currentUser!.id;

    // Count total likes
    final countRes = await Supabase.instance.client
        .from('likes')
        .select()
        .eq('post_id', widget.postId);

    // Check if current user already liked
    final userRes = await Supabase.instance.client
        .from('likes')
        .select()
        .eq('post_id', widget.postId)
        .eq('user_id', userId)
        .maybeSingle();

    setState(() {
      likeCount = countRes.length;
      liked = userRes != null;
    });
  }

  Future<void> _toggleLike() async {
    final userId = Supabase.instance.client.auth.currentUser!.id;

    if (liked) {
      await Supabase.instance.client
          .from('likes')
          .delete()
          .eq('post_id', widget.postId)
          .eq('user_id', userId);
    } else {
      await Supabase.instance.client.from('likes').insert({
        'post_id': widget.postId,
        'user_id': userId,
      });
    }
    _loadLikes();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          icon: Icon(
            liked ? Icons.favorite : Icons.favorite_border,
            color: liked ? Colors.red : null,
          ),
          onPressed: _toggleLike,
        ),
        Text('$likeCount'),
      ],
    );
  }
}

// *******************9. COMMENT PAGE ******************//

class CommentPage extends StatefulWidget {
  final int postId;
  CommentPage({required this.postId});

  @override
  _CommentPageState createState() => _CommentPageState();
}

class _CommentPageState extends State<CommentPage> {
  final _commentController = TextEditingController();
  List<Map<String, dynamic>> comments = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadComments();
  }

  Future<void> _loadComments() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final res = await Supabase.instance.client
          .from('comments')
          .select('id, content, created_at, profiles(username, avatar_url)')
          .eq('post_id', widget.postId)
          .order('created_at', ascending: true);

      setState(() {
        // The result `res` is already a List<Map<String, dynamic>>
        // so we can assign it directly.
        comments = res;
        _isLoading = false;
      });
    } catch (e) {
      // Handle potential errors, e.g., show a snackbar
      print('Error loading comments: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _addComment() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (_commentController.text.isEmpty || userId == null) return;

    await Supabase.instance.client.from('comments').insert({
      'post_id': widget.postId,
      'user_id': userId,
      'content': _commentController.text,
    });

    _commentController.clear();
    _loadComments();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Comments")),
      body: Column(
        children: [
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator())
                : comments.isEmpty
                ? Center(child: Text('No comments yet.'))
                : ListView.builder(
                    itemCount: comments.length,
                    itemBuilder: (_, index) {
                      final comment = comments[index];
                      final profile = comment['profiles'];

                      return ListTile(
                        leading: profile?['avatar_url'] != null
                            ? CircleAvatar(
                                backgroundImage: NetworkImage(
                                  profile!['avatar_url'],
                                ),
                              )
                            : CircleAvatar(child: Icon(Icons.person)),
                        title: Text(profile?['username'] ?? 'User'),
                        subtitle: Text(comment['content'] ?? ''),
                      );
                    },
                  ),
          ),
          Divider(height: 1),
          Padding(
            padding: EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    decoration: InputDecoration(hintText: "Add a comment"),
                  ),
                ),
                IconButton(icon: Icon(Icons.send), onPressed: _addComment),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

//***************** 10.EDIT POST PAGE ************************//
class EditPostPage extends StatefulWidget {
  final Post post;
  EditPostPage({required this.post});

  @override
  _EditPostPageState createState() => _EditPostPageState();
}

class _EditPostPageState extends State<EditPostPage> {
  late final TextEditingController _captionController;
  File? _newImage;
  String? _currentImageUrl;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _captionController = TextEditingController(text: widget.post.caption);
    _currentImageUrl = widget.post.imageUrl;
  }

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _pickNewImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        _newImage = File(picked.path);
      });
    }
  }

  Future<void> _savePostChanges() async {
    setState(() => _isLoading = true);

    String? updatedImageUrl = _currentImageUrl;
    if (_newImage != null) {
      // Upload the new image and get its public URL
      final fileName = DateTime.now().toIso8601String();
      final path = 'posts/$fileName.jpg';
      await Supabase.instance.client.storage
          .from('public')
          .upload(path, _newImage!);
      updatedImageUrl = Supabase.instance.client.storage
          .from('public')
          .getPublicUrl(path);
    }

    // Update the post in the database
    await Supabase.instance.client
        .from('posts')
        .update({
          'caption': _captionController.text,
          'image_url': updatedImageUrl,
        })
        .eq('id', widget.post.id);

    setState(() => _isLoading = false);
    Navigator.pop(context); // Go back to the previous page
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Edit Post")),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _captionController,
              decoration: InputDecoration(labelText: "Caption"),
            ),
            SizedBox(height: 10),
            if (_newImage != null)
              Image.file(_newImage!, height: 150)
            else if (_currentImageUrl != null && _currentImageUrl!.isNotEmpty)
              Image.network(_currentImageUrl!, height: 150),
            Row(
              children: [
                IconButton(icon: Icon(Icons.image), onPressed: _pickNewImage),
                Spacer(),
                ElevatedButton(
                  onPressed: _isLoading ? null : _savePostChanges,
                  child: _isLoading
                      ? CircularProgressIndicator()
                      : Text("Save"),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
