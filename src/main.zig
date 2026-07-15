// port of raylib example https://github.com/raysan5/raylib/blob/master/examples/core/core_2d_camera_mouse_zoom.c

const rl = @import("raylib");
const std = @import("std");
const COLUMNS = 100;
const ROWS = 100;
const MAX_ITERATION = 100;
const MAX_INIIAL_POPULATION = 100;
const FPS = 60;
const NUM_FRAMES = 3;
const max_input_chars = 10;
const MAX_SOUNDS = 100;

const ButtonType = enum {
    play,
    scores,
    rules,
    exit,
    start,
    speed,
};

const ButtonState = enum(u8) { normal, hover, pressed };
const GameState = enum { menu, scores, end, play, iterate, rules };
const GameSpeed = enum(u8) { slow = 1, normal = 2, fast = 4, max = 8 };

const Button = struct {
    texture: rl.Texture2D,
    sourceRec: rl.Rectangle,
    btnBounds: rl.Rectangle,
    frameHeight: f32,
    btnType: ButtonType,
    btnState: ButtonState = ButtonState.normal,
    btnAction: bool = false,
    pub fn setBtnState(self: *Button, btnState: ButtonState) void {
        self.btnState = btnState;
    }
    pub fn setBtnAction(self: *Button, btnAction: bool) void {
        self.btnAction = btnAction;
    }
};
pub fn main() anyerror!void {
    // Initialization
    //--------------------------------------------------------------------------------------
    const screenWidth = 800;
    const screenHeight = 800;
    var gameState = GameState.menu;
    var gameSpeed = GameSpeed.normal;
    var exitWindow = false;
    const codiColor = rl.Color{ .r = 163, .g = 237, .b = 0, .a = 255 };
    rl.initAudioDevice(); // Initialize audio device
    defer rl.closeAudioDevice(); // Close audio device

    rl.initWindow(screenWidth, screenHeight, "Game of Codilife");
    defer rl.closeWindow(); // Close window and OpenGL context
    //
    const logoMenuTexture: rl.Texture2D = try rl.loadTexture("resources/images/logo-big.png");
    defer rl.unloadTexture(logoMenuTexture);
    const examplesTexture: rl.Texture2D = try rl.loadTexture("resources/images/examples.png");
    defer rl.unloadTexture(examplesTexture);
    //---------------------------SOUND-------------------------------
    var soundArray: [100]rl.Sound = undefined;
    const clickSound = try rl.loadSound("resources/sounds/click.wav");
    defer rl.unloadSound(clickSound);
    const bloopSound = try rl.loadSound("resources/sounds/bloop.wav");
    defer rl.unloadSound(bloopSound);
    const keyboardSound = try rl.loadSound("resources/sounds/keyboard.wav");
    defer rl.unloadSound(keyboardSound);
    soundArray[0] = bloopSound;
    for (1..soundArray.len) |i| {
        soundArray[i] = rl.loadSoundAlias(soundArray[0]);
    }

    //--------------------PLAY BUTTONS------------------------------

    const startButtonTexture: rl.Texture2D = try rl.loadTexture("resources/images/start.png");
    defer rl.unloadTexture(startButtonTexture);
    const speedButtonTexture: rl.Texture2D = try rl.loadTexture("resources/images/speed.png");
    defer rl.unloadTexture(speedButtonTexture);
    const resetButtonTexture: rl.Texture2D = try rl.loadTexture("resources/images/reset.png");
    defer rl.unloadTexture(resetButtonTexture);
    const backButtonTexture: rl.Texture2D = try rl.loadTexture("resources/images/back.png");
    defer rl.unloadTexture(backButtonTexture);
    var startButton = Button{ .texture = startButtonTexture, .btnBounds = rl.Rectangle{ .x = 0, .y = 0, .width = 50, .height = 50 }, .frameHeight = 50, .sourceRec = rl.Rectangle{ .x = 0, .y = 0, .width = 50, .height = 50 }, .btnType = ButtonType.start };
    var speedButton = Button{ .texture = speedButtonTexture, .btnBounds = rl.Rectangle{ .x = 50, .y = 0, .width = 50, .height = 50 }, .frameHeight = 50, .sourceRec = rl.Rectangle{ .x = 0, .y = 0, .width = 50, .height = 50 }, .btnType = ButtonType.start };
    var resetButton = Button{ .texture = resetButtonTexture, .btnBounds = rl.Rectangle{ .x = 100, .y = 0, .width = 50, .height = 50 }, .frameHeight = 50, .sourceRec = rl.Rectangle{ .x = 0, .y = 0, .width = 50, .height = 50 }, .btnType = ButtonType.start };
    var backButton = Button{ .texture = backButtonTexture, .btnBounds = rl.Rectangle{ .x = 150, .y = 0, .width = 50, .height = 50 }, .frameHeight = 50, .sourceRec = rl.Rectangle{ .x = 0, .y = 0, .width = 50, .height = 50 }, .btnType = ButtonType.start };

    const text_box = rl.Rectangle{
        .x = @as(f32, @floatFromInt(screenWidth)) / 2.0 - 155,
        .y = screenHeight / 2,
        .width = 300,
        .height = 50,
    };
    //-------------------------------------------------------------

    // ---------------------MENU BUTTONS ---------------------
    //
    const playButton: rl.Texture2D = try rl.loadTexture("resources/images/play.png");
    defer rl.unloadTexture(playButton);
    const scoresButton: rl.Texture2D = try rl.loadTexture("resources/images/scores.png");
    defer rl.unloadTexture(scoresButton);
    const exitButton: rl.Texture2D = try rl.loadTexture("resources/images/exit.png");
    defer rl.unloadTexture(exitButton);
    const rulesButton: rl.Texture2D = try rl.loadTexture("resources/images/rules.png");
    defer rl.unloadTexture(rulesButton);

    const menuButtonsTextures = [_]rl.Texture2D{ playButton, rulesButton, scoresButton, exitButton };
    const menuButtonsTypes = [_]ButtonType{ .play, .rules, .scores, .exit };
    var menuButtons: [menuButtonsTextures.len]Button = undefined;
    for (menuButtonsTextures, 0.., menuButtonsTypes) |button, index, buttonType| {
        const frameHeight = @as(f32, @floatFromInt(button.height)) / @as(f32, @floatFromInt(NUM_FRAMES));
        const sourceRec: rl.Rectangle = .{ .x = 0, .y = 0, .width = @as(f32, @floatFromInt(button.width)), .height = frameHeight };
        const btnBounds: rl.Rectangle = .{ .x = @as(f32, @floatFromInt(screenWidth)) / 2.0 - @as(f32, @floatFromInt(button.width)) / 2.0, .y = @as(f32, @floatFromInt(screenHeight)) / 2.0 - @as(f32, @floatFromInt(@as(i32, @intCast(menuButtons.len)) * button.height)) / 5.0 + @as(f32, @floatFromInt(@as(i32, @intCast(index)) * button.height)) / 2.0, .width = @as(f32, @floatFromInt(button.width)), .height = frameHeight };

        menuButtons[index] = Button{ .texture = button, .btnBounds = btnBounds, .frameHeight = frameHeight, .sourceRec = sourceRec, .btnType = buttonType };
    }
    // --------------------------------------------------

    const image = try rl.loadImage("resources/images/lime.png"); // Loaded in CPU memory (RAM)
    const texture = try rl.loadTextureFromImage(image); // Image converted to texture, GPU memory (VRAM)
    rl.unloadImage(image);
    defer rl.unloadTexture(texture); // Texture unloading
    var camera = rl.Camera2D{
        .target = .{ .x = 0, .y = 0 },
        .offset = .{ .x = 0, .y = 0 },
        .zoom = 1.0,
        .rotation = 0,
    };
    const offset: i32 = 50 * 50;
    const size: i32 = 50;
    var last_index_updated: usize = std.math.maxInt(usize);

    var board: [COLUMNS * ROWS]bool = @splat(false);

    rl.setTargetFPS(FPS); // Set our game to run at 60 frames-per-second
    var frameCounter: u8 = 0;
    var iteration: u32 = 0;
    var population: usize = 0;
    var player_name: [max_input_chars:0]u8 = @splat(0);
    var letter_count: usize = 0;
    const highscores_file = "storage.data";
    const number_of_highscores = 10;
    var data: [number_of_highscores * max_input_chars + number_of_highscores * @sizeOf(usize)]u8 = @splat(0);
    var score_loaded = false;
    var score_saved = false;
    var rules_page: u8 = 1;
    var current_sound: u8 = 0;

    //--------------------------------------------------------------------------------------

    // Main game loop
    while (!rl.windowShouldClose() and !exitWindow) { // Detect window close button or ESC key
        // Update
        //----------------------------------------------------------------------------------
        const mousePoint = rl.getMousePosition();
        switch (gameState) {
            .play, .end, .iterate => {
                frameCounter += 1;
                if (frameCounter > 254) {
                    frameCounter = 0;
                }

                // Translate based on mouse right click
                if (rl.isMouseButtonDown(.right)) {
                    var delta = rl.getMouseDelta();
                    delta = rl.math.vector2Scale(delta, -1.0 / camera.zoom);
                    camera.target = rl.math.vector2Add(camera.target, delta);
                }

                // Zoom based on mouse wheel
                const wheel = rl.getMouseWheelMove();
                if (wheel != 0) {
                    // Get the world point that is under the mouse
                    const mouseWorldPos = rl.getScreenToWorld2D(rl.getMousePosition(), camera);

                    // Set the offset to where the mouse is
                    camera.offset = rl.getMousePosition();

                    // Set the target to match, so that the camera maps the world space point
                    // under the cursor to the screen space point under the cursor at any zoom
                    camera.target = mouseWorldPos;

                    // Zoom increment
                    var scaleFactor = 1.0 + (0.25 * @abs(wheel));
                    if (wheel < 0) {
                        scaleFactor = 1.0 / scaleFactor;
                    }
                    camera.zoom = rl.math.clamp(camera.zoom * scaleFactor, 0.125, 64.0);
                }
                const mouseWorldPos = rl.getScreenToWorld2D(rl.getMousePosition(), camera);
                const mouseXPosition = @as(i32, @intFromFloat(mouseWorldPos.x));
                const mouseYPosition = @as(i32, @intFromFloat(mouseWorldPos.y));
                population = get_population(&board);

                //Clear buttons
                startButton.setBtnState(ButtonState.normal);
                speedButton.setBtnState(ButtonState.normal);
                resetButton.setBtnState(ButtonState.normal);
                backButton.setBtnState(ButtonState.normal);
                if (rl.checkCollisionPointRec(mousePoint, speedButton.btnBounds)) {
                    if (rl.isMouseButtonDown(.left)) {
                        speedButton.setBtnState(.pressed);
                    } else {
                        speedButton.setBtnState(.hover);
                    }
                    if (rl.isMouseButtonReleased(.left)) {
                        speedButton.setBtnAction(true);
                        rl.playSound(clickSound);
                    }
                } else if (rl.checkCollisionPointRec(mousePoint, resetButton.btnBounds)) {
                    if (rl.isMouseButtonDown(.left)) {
                        resetButton.setBtnState(.pressed);
                    } else {
                        resetButton.setBtnState(.hover);
                    }
                    if (rl.isMouseButtonReleased(.left)) {
                        resetButton.setBtnAction(true);
                        rl.playSound(clickSound);
                    }
                } else if (rl.checkCollisionPointRec(mousePoint, backButton.btnBounds)) {
                    if (rl.isMouseButtonDown(.left)) {
                        backButton.setBtnState(.pressed);
                    } else {
                        backButton.setBtnState(.hover);
                    }
                    if (rl.isMouseButtonReleased(.left)) {
                        backButton.setBtnAction(true);
                        rl.playSound(clickSound);
                    }
                } else if (gameState == .play) {
                    if (rl.checkCollisionPointRec(mousePoint, startButton.btnBounds)) {
                        if (rl.isMouseButtonDown(.left)) {
                            startButton.setBtnState(.pressed);
                        } else {
                            startButton.setBtnState(.hover);
                        }
                        if (rl.isMouseButtonReleased(.left)) {
                            startButton.setBtnAction(true);
                            rl.playSound(clickSound);
                        }
                    } else if (rl.isMouseButtonDown(.left)) {
                        for (0..COLUMNS) |i| {
                            for (0..ROWS) |j| {
                                if (mouseXPosition > @as(i32, @intCast(i * size)) - offset and mouseXPosition < @as(i32, @intCast(i * size)) + size - offset) {
                                    if (mouseYPosition > @as(i32, @intCast(j * size)) - offset and mouseYPosition < @as(i32, @intCast(j * size)) + size - offset) {
                                        const index = i + j * COLUMNS;
                                        if (index != last_index_updated and (population < MAX_INIIAL_POPULATION or (population == MAX_INIIAL_POPULATION and board[i + j * COLUMNS]))) {
                                            board[i + j * COLUMNS] = !board[i + j * COLUMNS];
                                            last_index_updated = index;
                                            rl.playSound(soundArray[current_sound]);
                                            current_sound += 1;
                                            if (current_sound >= MAX_SOUNDS) {
                                                current_sound = 0;
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    } else if (rl.isMouseButtonReleased(.left)) {
                        last_index_updated = std.math.maxInt(usize);
                    }
                }

                if (resetButton.btnAction or backButton.btnAction) {
                    if (backButton.btnAction) {
                        gameState = .menu;
                        backButton.setBtnAction(false);
                    } else {
                        gameState = .play;
                        resetButton.setBtnAction(false);
                    }
                    score_saved = false;
                    iteration = 0;
                    frameCounter = 0;
                    for (0..board.len) |i| {
                        board[i] = false;
                    }
                    gameSpeed = .normal;
                } else if (startButton.btnAction) {
                    gameState = .iterate;
                    startButton.setBtnAction(false);
                } else if (speedButton.btnAction) {
                    const speed = @intFromEnum(gameSpeed) * 2;
                    if (speed > @intFromEnum(GameSpeed.max)) {
                        gameSpeed = .slow;
                    } else {
                        gameSpeed = @enumFromInt(speed);
                    }
                    speedButton.setBtnAction(false);
                }
                if (gameState == .iterate) {
                    if (frameCounter % (FPS / (5 * @intFromEnum(gameSpeed))) == 0) {
                        get_next_state(&board);
                        iteration += 1;
                        frameCounter = 0;
                    }
                    if (iteration >= MAX_ITERATION) {
                        gameState = .end;
                    }
                } else if (gameState == .end) {
                    // Get char pressed (unicode character) on the queue
                    // Check if more characters have been pressed on the same frame
                    var key = rl.getKeyPressed();
                    while (key != .null) : (key = rl.getKeyPressed()) {
                        // NOTE: Only allow keys in range [32..125]
                        const keyInt: c_int = @intFromEnum(key);
                        if ((keyInt >= 32) and (keyInt <= 125) and (letter_count < player_name.len)) {
                            player_name[letter_count] = @intCast(keyInt);
                            rl.playSound(keyboardSound);
                            letter_count += 1;
                        }
                    }

                    if (rl.isKeyPressed(.backspace)) {
                        if (letter_count <= 1) {
                            letter_count = 0;
                        } else {
                            letter_count -= 1;
                            rl.playSound(keyboardSound);
                        }
                        player_name[letter_count] = 0;
                    }
                    if (rl.isKeyPressed(.enter) and !score_saved and player_name[0] != '\x00') {
                        rl.playSound(keyboardSound);
                        gameState = .play;
                        resetButton.setBtnAction(true);
                        std.mem.copyForwards(u8, &data, rl.loadFileData(highscores_file) catch &data);
                        for (0..number_of_highscores) |index| {
                            const result = std.mem.readInt(usize, data[index * @sizeOf(usize) + max_input_chars * index ..][0..@sizeOf(usize)], .native);
                            if (population > result) {
                                @memmove(data[(index + 1) * @sizeOf(usize) + max_input_chars * (index + 1) ..], data[index * @sizeOf(usize) + max_input_chars * index .. data.len - (@sizeOf(usize) + max_input_chars)]);
                                std.mem.writeInt(usize, data[index * @sizeOf(usize) + max_input_chars * index ..][0..@sizeOf(usize)], population, .native);
                                @memcpy(data[index * @sizeOf(usize) + max_input_chars * index + @sizeOf(usize) ..][0..max_input_chars], &player_name);
                                break;
                            }
                        }
                        score_saved = rl.saveFileData(highscores_file, &data);
                    }
                }

                startButton.sourceRec.y = @intFromEnum(startButton.btnState) * startButton.frameHeight;
                speedButton.sourceRec.y = @intFromEnum(speedButton.btnState) * speedButton.frameHeight;
                resetButton.sourceRec.y = @intFromEnum(resetButton.btnState) * resetButton.frameHeight;
                backButton.sourceRec.y = @intFromEnum(backButton.btnState) * backButton.frameHeight;
            },
            .menu => {
                for (0..menuButtons.len) |index| {
                    if (rl.checkCollisionPointRec(mousePoint, menuButtons[index].btnBounds)) {
                        if (rl.isMouseButtonDown(rl.MouseButton.left)) {
                            menuButtons[index].setBtnState(ButtonState.pressed);
                        } else {
                            menuButtons[index].setBtnState(ButtonState.hover);
                        }

                        if (rl.isMouseButtonReleased(rl.MouseButton.left)) {
                            menuButtons[index].setBtnAction(true);
                            rl.playSound(clickSound);
                        }
                    } else {
                        menuButtons[index].setBtnState(ButtonState.normal);
                    }
                }
                for (0..menuButtons.len) |index| {
                    if (menuButtons[index].btnAction) {
                        switch (menuButtons[index].btnType) {
                            .play => {
                                gameState = .play;
                            },
                            .scores => {
                                gameState = .scores;
                            },
                            .exit => {
                                exitWindow = true;
                            },
                            .rules => {
                                gameState = .rules;
                            },
                            .speed, .start => {},
                        }
                        menuButtons[index].setBtnAction(false);
                    }
                    menuButtons[index].sourceRec.y = @intFromEnum(menuButtons[index].btnState) * menuButtons[index].frameHeight;
                }
            },
            .rules => {
                if (rl.isMouseButtonReleased(rl.MouseButton.left)) {
                    rules_page += 1;
                    if (rules_page > 3) {
                        gameState = .menu;
                        rules_page = 1;
                    }
                }
            },
            .scores => {
                if (!score_loaded) {
                    std.mem.copyForwards(u8, &data, rl.loadFileData(highscores_file) catch &data);
                    score_loaded = true;
                }
                if (rl.isMouseButtonReleased(rl.MouseButton.left)) {
                    gameState = .menu;
                }
            },
        }
        //----------------------------------------------------------------------------------

        // Draw
        //----------------------------------------------------------------------------------
        rl.beginDrawing();
        defer rl.endDrawing();

        const backgroudColor = rl.Color{ .r = 0, .g = 131, .b = 148, .a = 0 };
        rl.clearBackground(backgroudColor);

        switch (gameState) {
            .play, .end, .iterate => {
                {
                    camera.begin();
                    defer camera.end();
                    drawGrid(&board, COLUMNS, ROWS, size, offset, texture);
                }

                rl.drawTextureRec(startButton.texture, startButton.sourceRec, rl.Vector2{ .x = startButton.btnBounds.x, .y = startButton.btnBounds.y }, .white);
                rl.drawTextureRec(speedButton.texture, speedButton.sourceRec, rl.Vector2{ .x = speedButton.btnBounds.x, .y = speedButton.btnBounds.y }, .white);
                rl.drawTextureRec(resetButton.texture, resetButton.sourceRec, rl.Vector2{ .x = resetButton.btnBounds.x, .y = resetButton.btnBounds.y }, .white);
                rl.drawTextureRec(backButton.texture, backButton.sourceRec, rl.Vector2{ .x = backButton.btnBounds.x, .y = backButton.btnBounds.y }, .white);
                if (gameState == .end) {
                    rl.drawText(rl.textFormat("Your score is %d", .{population}), (screenWidth / 2) - 250, screenHeight / 2 - 130, 60, .green);
                    rl.drawRectangleRec(text_box, .light_gray);
                    rl.drawRectangleLines(
                        @intFromFloat(text_box.x),
                        @intFromFloat(text_box.y),
                        @intFromFloat(text_box.width),
                        @intFromFloat(text_box.height),
                        .red,
                    );

                    rl.drawText(&player_name, @intFromFloat(text_box.x + 5), @intFromFloat(text_box.y + 8), 40, .maroon);

                    if (letter_count < max_input_chars) { // Draw blinking underscore char
                        if (((frameCounter / 20) % 2) == 0) {
                            rl.drawText("_", @as(i32, @intFromFloat(text_box.x)) + 8 + rl.measureText(&player_name, 40), @intFromFloat(text_box.y + 12), 40, .maroon);
                        }
                    }
                } else {
                    rl.drawText(rl.textFormat("Iteration: %d   Population %d  Speed %d", .{ iteration, population, @intFromEnum(gameSpeed) }), 10, 70, 30, codiColor);
                }
            },
            .menu => {
                rl.drawTextureRec(logoMenuTexture, rl.Rectangle{ .x = 0, .y = 0, .width = @as(f32, @floatFromInt(logoMenuTexture.width)), .height = @as(f32, @floatFromInt(logoMenuTexture.height)) }, rl.Vector2{ .x = screenWidth / 4, .y = 70 }, .white);
                for (menuButtons) |button| {
                    rl.drawTextureRec(button.texture, button.sourceRec, rl.Vector2{ .x = button.btnBounds.x, .y = button.btnBounds.y }, .white);
                }
            },
            .rules => {
                const fontSize = 43;
                const fontSize2 = 30;
                const fontColor = codiColor;
                switch (rules_page) {
                    1 => {
                        rl.drawText("You have 100 limes available.", 5, 250, fontSize, fontColor);
                        rl.drawText("Arrange them so that after 100", 5, 300, fontSize, fontColor);
                        rl.drawText("iterations, the lime population is", 5, 350, fontSize, fontColor);
                        rl.drawText("as large as possible.", 5, 400, fontSize, fontColor);
                        rl.drawText("You don't have to use them all.", 5, 450, fontSize, fontColor);
                        rl.drawText("The rules of the Game of Life apply.", 5, 500, fontSize, fontColor);
                    },
                    2 => {
                        rl.drawText("Controls", 5, 300, fontSize, fontColor);
                        rl.drawText("Mouse left button to set initial seed", 5, 350, fontSize, fontColor);
                        rl.drawText("Mouse right button drag to move", 5, 400, fontSize, fontColor);
                        rl.drawText("Scroll to zoom", 5, 450, fontSize, fontColor);
                    },
                    3 => {
                        rl.drawText("Game of Life Rules", 5, 50, fontSize, fontColor);
                        rl.drawText("For a space that is populated:", 5, 100, fontSize, fontColor);
                        rl.drawText("Each cell with one or", 5, 170, fontSize2, fontColor);
                        rl.drawText("no neighbors dies,", 5, 220, fontSize2, fontColor);
                        rl.drawText("as if by solitude.", 5, 270, fontSize2, fontColor);
                        rl.drawText("Each cell with four", 5, 330, fontSize2, fontColor);
                        rl.drawText("or more neighbors dies,", 5, 380, fontSize2, fontColor);
                        rl.drawText("as if by overpopulation.", 5, 430, fontSize2, fontColor);
                        rl.drawText("Each cell with two or three", 5, 500, fontSize2, fontColor);
                        rl.drawText("neighbors survives.", 5, 550, fontSize2, fontColor);
                        rl.drawText("For a space that is unpopulated:", 5, 610, fontSize, fontColor);
                        rl.drawText("Each cell with three", 5, 670, fontSize2, fontColor);
                        rl.drawText("neighbors becomes populated.", 5, 720, fontSize2, fontColor);
                        rl.drawTextureRec(examplesTexture, rl.Rectangle{ .x = 0, .y = 0, .width = @as(f32, @floatFromInt(examplesTexture.width)), .height = @as(f32, @floatFromInt(examplesTexture.height)) }, rl.Vector2{ .x = screenWidth / 4 + 270, .y = 170 }, .white);
                    },
                    else => {},
                }
            },
            .scores => {
                const fontSize = 40;
                rl.drawText("HIGHSCORES", @as(f32, @floatFromInt(screenWidth)) / 2 - 60 * 3, screenHeight / 4 - 50, fontSize, codiColor);
                for (0..number_of_highscores) |index| {
                    const result = std.mem.readInt(usize, data[index * @sizeOf(usize) + max_input_chars * index ..][0..@sizeOf(usize)], .native);
                    var name: [max_input_chars + 1]u8 = @splat(0);
                    @memcpy(name[0..max_input_chars], data[index * @sizeOf(usize) + max_input_chars * index + @sizeOf(usize) ..][0..max_input_chars]);
                    var text: [:0]const u8 = undefined;
                    switch (name[0]) {
                        '\x00' => {
                            text = rl.textFormat("%d.", .{index + 1});
                        },
                        else => {
                            text = rl.textFormat("%d. %s - %d", .{ index + 1, name[0..], result });
                        },
                    }
                    rl.drawText(text, @as(f32, @floatFromInt(screenWidth)) / 2 - 60 * 3, screenHeight / 4 - 50 + @as(i32, @intCast((index + 1) * 40)), fontSize, codiColor);
                }
            },
        }

        //----------------------------------------------------------------------------------
    }
}

fn drawGrid(board: []bool, columns: usize, rows: usize, size: usize, offset: i32, texture: rl.Texture2D) void {
    for (0..columns) |i| {
        for (0..rows) |j| {
            if (board[i + j * columns]) {
                rl.drawTexture(
                    texture,
                    @as(i32, @intCast(i * size)) - offset,
                    @as(i32, @intCast(j * size)) - offset,
                    .white,
                );
            } else {
                rl.drawRectangleLines(@as(i32, @intCast(i * size)) - offset, @as(i32, @intCast(j * size)) - offset, @intCast(size), @intCast(size), .black);
            }
        }
    }
}

fn get_next_state(board: []bool) void {
    var alive_board: [COLUMNS * ROWS]usize = undefined;
    for (0..alive_board.len) |i| {
        alive_board[i] = get_alive_neighbors(board, COLUMNS, i);
    }

    for (0..board.len) |i| {
        const alive = board[i];
        const alive_neighbors = alive_board[i];
        if (!alive) {
            if (alive_neighbors == 3) {
                board[i] = true;
            }
            continue;
        }
        switch (alive_neighbors) {
            2, 3 => {
                continue;
            },
            else => {
                board[i] = false;
            },
        }
    }
}

fn get_alive_neighbors(board: []bool, size: usize, index: usize) usize {
    const signed_index = @as(i65, @intCast(index));
    const signed_size = @as(i65, @intCast(size));
    const neighbors_indices = [_]i65{ signed_index - signed_size - 1, signed_index - signed_size, signed_index - signed_size + 1, signed_index - 1, signed_index + 1, signed_index + signed_size - 1, signed_index + signed_size, signed_index + signed_size + 1 };
    var alive: usize = 0;
    for (neighbors_indices) |i| {
        if (i < 0 or i >= board.len) {
            continue;
        }
        if (board[@intCast(i)]) {
            alive += 1;
        }
    }
    return alive;
}

fn get_population(board: []bool) usize {
    var population: usize = 0;
    for (0..board.len) |i| {
        if (board[i]) {
            population += 1;
        }
    }
    return population;
}
