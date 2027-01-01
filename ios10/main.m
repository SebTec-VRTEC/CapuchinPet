// Capuchin pet for iOS 10 (UIKit, works on 32-bit iPhone 5 / 5c).
#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>
#import <WebKit/WebKit.h>

static const NSTimeInterval kVideoEvery = 5 * 60;
static NSString *const kPlayerURL =
    @"https://www.tiktok.com/player/v1/7720348376998350111?autoplay=1&rel=0";

@interface PetController : UIViewController
- (void)tick;
@end

@implementation PetController {
    double food, fun, energy, cleanliness, lastUpdate, nextVideo;
    NSInteger xp;
    BOOL asleep, watching;
    UILabel *levelLabel, *countdownLabel, *moodLabel;
    UIProgressView *bars[4];
    UIImageView *monkey;
    UIView *videoView;
    AVPlayer *player;
    NSMutableArray<UIButton *> *careButtons;
}

- (double)now { return [NSDate date].timeIntervalSince1970; }
static double clamp(double v) { return MAX(0, MIN(100, v)); }

- (UILabel *)label:(CGFloat)size frame:(CGRect)frame {
    UILabel *l = [[UILabel alloc] initWithFrame:frame];
    l.font = [UIFont boldSystemFontOfSize:size];
    l.textAlignment = NSTextAlignmentCenter;
    l.textColor = [UIColor whiteColor];
    [self.view addSubview:l];
    return l;
}

- (UIButton *)button:(NSString *)title frame:(CGRect)frame action:(SEL)action {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    b.frame = frame;
    [b setTitle:title forState:UIControlStateNormal];
    [b setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    b.backgroundColor = [UIColor purpleColor];
    b.layer.cornerRadius = 10;
    [b addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:b];
    return b;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    [self load];
    CGFloat w = self.view.bounds.size.width, h = self.view.bounds.size.height;
    self.view.backgroundColor = [UIColor colorWithRed:0.25 green:0.65 blue:0.55 alpha:1];

    [self label:28 frame:CGRectMake(0, 24, w, 32)].text = @"Capuchin";
    levelLabel = [self label:15 frame:CGRectMake(0, 56, w, 18)];
    countdownLabel = [self label:13 frame:CGRectMake(0, 74, w, 18)];
    [self button:@"Play video now" frame:CGRectMake(w / 2 - 80, 96, 160, 30) action:@selector(startVideo)];

    NSArray *names = @[@"Food", @"Fun", @"Energy", @"Clean"];
    for (int i = 0; i < 4; i++) {
        CGFloat y = 134 + i * 20;
        UILabel *l = [self label:13 frame:CGRectMake(16, y, 60, 18)];
        l.text = names[i];
        l.textAlignment = NSTextAlignmentLeft;
        bars[i] = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
        bars[i].frame = CGRectMake(80, y + 8, w - 96, 4);
        [self.view addSubview:bars[i]];
    }
    moodLabel = [self label:17 frame:CGRectMake(0, 216, w, 24)];

    monkey = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"monkey.png"]];
    monkey.contentMode = UIViewContentModeScaleAspectFit;
    monkey.userInteractionEnabled = YES;
    [monkey addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(play)]];
    [self.view addSubview:monkey];

    careButtons = [NSMutableArray array];
    NSArray *titles = @[@"Feed", @"Play", @"Wash", @"Sleep"];
    SEL actions[4] = {@selector(feed), @selector(play), @selector(wash), @selector(sleepOrWake)};
    CGFloat bw = (w - 40) / 4;
    for (int i = 0; i < 4; i++) {
        [careButtons addObject:[self button:titles[i]
                                      frame:CGRectMake(8 + i * (bw + 8), h - 52, bw, 44)
                                     action:actions[i]]];
    }

    [NSTimer scheduledTimerWithTimeInterval:1 target:self selector:@selector(tick) userInfo:nil repeats:YES];
    [self tick];
}

// The space between the mood text and the buttons.
- (CGRect)stage {
    CGSize s = self.view.bounds.size;
    return CGRectMake(0, 244, s.width, s.height - 244 - 60);
}

- (void)layoutMonkey {
    CGRect stage = [self stage];
    NSInteger level = 1 + xp / 100;
    CGFloat side = MIN(stage.size.width, stage.size.height) * MIN(1.0, 0.65 + (level - 1) * 0.05);
    monkey.frame = CGRectMake(CGRectGetMidX(stage) - side / 2, CGRectGetMaxY(stage) - side, side, side);
}

- (void)tick {
    double now = [self now];
    double minutes = MAX(0, (now - lastUpdate) / 60);
    lastUpdate = now;
    food = clamp(food - minutes * 0.8);
    fun = clamp(fun - minutes);
    cleanliness = clamp(cleanliness - minutes * 0.5);
    energy = clamp(energy + minutes * (asleep ? 8 : -0.6));
    if (asleep && energy >= 100) asleep = NO;
    if (!watching && now >= nextVideo) [self startVideo];
    [self refresh];
}

- (void)refresh {
    NSInteger level = 1 + xp / 100;
    NSString *stageName = level < 3 ? @"Baby" : level < 6 ? @"Kid" : level < 10 ? @"Teen" : @"Legend";
    levelLabel.text = [NSString stringWithFormat:@"%@ - Level %ld", stageName, (long)level];
    int left = (int)MAX(0, nextVideo - [self now]);
    countdownLabel.text = watching ? @"Video time!"
        : [NSString stringWithFormat:@"Next video in %d:%02d", left / 60, left % 60];
    double values[4] = {food, fun, energy, cleanliness};
    for (int i = 0; i < 4; i++) {
        bars[i].progress = values[i] / 100;
        bars[i].progressTintColor = values[i] < 25 ? [UIColor redColor] : [UIColor purpleColor];
    }
    moodLabel.text = watching ? @"I am the video now" : asleep ? @"Zzz..." : food < 25 ? @"I'm hungry!"
        : energy < 25 ? @"So sleepy..." : cleanliness < 25 ? @"I stink." : fun < 25 ? @"I'm bored!" : @"Ooh ooh ah ah!";
    [careButtons[3] setTitle:asleep ? @"Wake" : @"Sleep" forState:UIControlStateNormal];
    self.view.alpha = asleep ? 0.75 : 1;
    if (!watching) [self layoutMonkey];
    [self save];
}

- (void)bounce {
    [UIView animateWithDuration:0.12 animations:^{ self->monkey.transform = CGAffineTransformMakeScale(1.08, 1.08); }
                     completion:^(BOOL done) {
        [UIView animateWithDuration:0.12 animations:^{ self->monkey.transform = CGAffineTransformIdentity; }];
    }];
}

- (void)feed {
    if (watching || asleep || food >= 95) return;
    food = clamp(food + 20); cleanliness = clamp(cleanliness - 4); xp += 10;
    [self refresh]; [self bounce];
}
- (void)play {
    if (watching || asleep || energy < 10 || fun >= 95) return;
    fun = clamp(fun + 18); energy = clamp(energy - 8); xp += 12;
    [self refresh]; [self bounce];
}
- (void)wash {
    if (watching || asleep || cleanliness >= 95) return;
    cleanliness = clamp(cleanliness + 35); xp += 8;
    [self refresh]; [self bounce];
}
- (void)sleepOrWake {
    if (watching) return;
    asleep = !asleep;
    [self refresh];
}

// His whole body turns into the video. A video.mp4 inside the app is used if there is one.
- (void)startVideo {
    if (watching) return;
    watching = YES;
    asleep = NO;
    videoView = [[UIView alloc] initWithFrame:[self stage]];
    videoView.backgroundColor = [UIColor blackColor];
    NSURL *file = [[NSBundle mainBundle] URLForResource:@"video" withExtension:@"mp4"];
    if (file) {
        [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryPlayback error:nil];
        AVPlayerItem *item = [AVPlayerItem playerItemWithURL:file];
        player = [AVPlayer playerWithPlayerItem:item];
        AVPlayerLayer *layer = [AVPlayerLayer playerLayerWithPlayer:player];
        layer.frame = videoView.bounds;
        [videoView.layer addSublayer:layer];
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(stopVideo)
            name:AVPlayerItemDidPlayToEndTimeNotification object:item];
        [player play];
    } else {
        WKWebViewConfiguration *config = [WKWebViewConfiguration new];
        config.allowsInlineMediaPlayback = YES;
        config.mediaTypesRequiringUserActionForPlayback = WKAudiovisualMediaTypeNone;
        WKWebView *web = [[WKWebView alloc] initWithFrame:videoView.bounds configuration:config];
        [web loadRequest:[NSURLRequest requestWithURL:[NSURL URLWithString:kPlayerURL]]];
        [videoView addSubview:web];
        // The web player may not work on iOS 10, so there has to be a way out.
        UIButton *back = [self button:@"Turn back" frame:CGRectZero action:@selector(stopVideo)];
        back.frame = CGRectMake(videoView.bounds.size.width - 110, 8, 100, 32);
        [videoView addSubview:back];
    }
    [self.view addSubview:videoView];
    monkey.hidden = YES;
    [self refresh];
}

- (void)stopVideo {
    if (!watching) return;
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [player pause];
    player = nil;
    [videoView removeFromSuperview];
    videoView = nil;
    watching = NO;
    monkey.hidden = NO;
    nextVideo = [self now] + kVideoEvery;
    fun = clamp(fun + 15);
    [self refresh];
}

- (void)load {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    [d registerDefaults:@{@"food": @80, @"fun": @80, @"energy": @80, @"clean": @80,
                          @"last": @([self now]), @"next": @([self now] + kVideoEvery)}];
    food = [d doubleForKey:@"food"]; fun = [d doubleForKey:@"fun"];
    energy = [d doubleForKey:@"energy"]; cleanliness = [d doubleForKey:@"clean"];
    lastUpdate = [d doubleForKey:@"last"]; nextVideo = [d doubleForKey:@"next"];
    xp = [d integerForKey:@"xp"]; asleep = [d boolForKey:@"asleep"];
}

- (void)save {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    [d setDouble:food forKey:@"food"]; [d setDouble:fun forKey:@"fun"];
    [d setDouble:energy forKey:@"energy"]; [d setDouble:cleanliness forKey:@"clean"];
    [d setDouble:lastUpdate forKey:@"last"]; [d setDouble:nextVideo forKey:@"next"];
    [d setInteger:xp forKey:@"xp"]; [d setBool:asleep forKey:@"asleep"];
}
@end

@interface AppDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation AppDelegate
- (BOOL)application:(UIApplication *)app didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    self.window.rootViewController = [PetController new];
    [self.window makeKeyAndVisible];
    return YES;
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([AppDelegate class]));
    }
}
