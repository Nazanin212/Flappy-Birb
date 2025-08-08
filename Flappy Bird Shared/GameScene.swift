import SpriteKit

class GameScene: SKScene, SKPhysicsContactDelegate {
    
    private var bird: SKSpriteNode!
    private var pipePair: SKNode!
    private var moveAndRemovePipes: SKAction!
    private var gameStarted = false
    private var score = 0
    private var scoreLabel: SKLabelNode!
    private var restartLabel: SKLabelNode!

    struct PhysicsCategory {
        static let bird: UInt32 = 1 << 0
        static let pipe: UInt32 = 1 << 1
        static let ground: UInt32 = 1 << 2
        static let scoreZone: UInt32 = 1 << 3
    }
    
    override func didMove(to view: SKView) {
        physicsWorld.contactDelegate = self
        backgroundColor = SKColor.cyan
        
        setupBird()
        setupGround()
        setupScoreLabel()
    }
    
    private func setupBird() {
        bird = SKSpriteNode(imageNamed: "bird")
        bird.size = CGSize(width: 40, height: 40)
        bird.position = CGPoint(x: frame.width * 0.3, y: frame.midY)
        bird.zPosition = 10
        
        bird.physicsBody = SKPhysicsBody(circleOfRadius: bird.size.height / 2)
        bird.physicsBody?.categoryBitMask = PhysicsCategory.bird
        bird.physicsBody?.collisionBitMask = PhysicsCategory.ground | PhysicsCategory.pipe
        bird.physicsBody?.contactTestBitMask = PhysicsCategory.ground | PhysicsCategory.pipe | PhysicsCategory.scoreZone
        bird.physicsBody?.affectedByGravity = false
        bird.physicsBody?.isDynamic = true
        
        addChild(bird)
    }
    
    private func setupGround() {
        let groundHeight: CGFloat = 50
        let ground = SKSpriteNode(color: .brown, size: CGSize(width: frame.width, height: groundHeight))
        ground.position = CGPoint(x: frame.midX, y: groundHeight / 2)
        ground.zPosition = 15
        addChild(ground)
        
        ground.physicsBody = SKPhysicsBody(rectangleOf: ground.size)
        ground.physicsBody?.isDynamic = false
        ground.physicsBody?.categoryBitMask = PhysicsCategory.ground
    }
    
    private func setupScoreLabel() {
        scoreLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
        scoreLabel.position = CGPoint(x: frame.midX, y: frame.height - 100)
        scoreLabel.fontSize = 40
        scoreLabel.zPosition = 20
        scoreLabel.text = "Score: 0"
        addChild(scoreLabel)
    }
    
    private func spawnPipes() {
        let pipeGap: CGFloat = bird.size.height * 5
        let pipeWidth: CGFloat = 60
        let extraPipeHeight: CGFloat = 100  // Extend pipe above the screen

        let maxOffset = (frame.height / 2) - pipeGap / 2 - 20 // 20 is padding from edges
            let randomPipePosition = CGFloat.random(in: -maxOffset...maxOffset)
        
        // Top pipe (green rectangle)
        let pipeTopHeight = frame.height + extraPipeHeight
        let pipeTop = SKSpriteNode(color: .green, size: CGSize(width: pipeWidth, height: pipeTopHeight))
        pipeTop.position = CGPoint(
            x: frame.width + pipeWidth,
            y: frame.midY + pipeGap / 2 + randomPipePosition + pipeTopHeight / 2
        )
        pipeTop.zPosition = 5
        
        // Bottom pipe (green rectangle)
        let pipeBottomHeight = frame.height
        let pipeBottom = SKSpriteNode(color: .green, size: CGSize(width: pipeWidth, height: pipeBottomHeight))
        pipeBottom.position = CGPoint(
            x: frame.width + pipeWidth,
            y: frame.midY - pipeGap / 2 + randomPipePosition - pipeBottomHeight / 2
        )
        pipeBottom.zPosition = 5
        
        pipeTop.physicsBody = SKPhysicsBody(rectangleOf: pipeTop.size)
        pipeTop.physicsBody?.isDynamic = false
        pipeTop.physicsBody?.categoryBitMask = PhysicsCategory.pipe
        pipeTop.physicsBody?.contactTestBitMask = PhysicsCategory.bird
        
        pipeBottom.physicsBody = SKPhysicsBody(rectangleOf: pipeBottom.size)
        pipeBottom.physicsBody?.isDynamic = false
        pipeBottom.physicsBody?.categoryBitMask = PhysicsCategory.pipe
        pipeBottom.physicsBody?.contactTestBitMask = PhysicsCategory.bird
        
        // Score zone (invisible thin rectangle)
        let scoreNode = SKNode()
        scoreNode.position = CGPoint(x: frame.width + pipeWidth + pipeTop.size.width/2, y: frame.midY)
        scoreNode.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: 1, height: frame.height))
        scoreNode.physicsBody?.isDynamic = false
        scoreNode.physicsBody?.categoryBitMask = PhysicsCategory.scoreZone
        scoreNode.physicsBody?.contactTestBitMask = PhysicsCategory.bird
        
        pipePair = SKNode()
        pipePair.addChild(pipeTop)
        pipePair.addChild(pipeBottom)
        pipePair.addChild(scoreNode)
        pipePair.name = "pipePair"
        
        let distanceToMove = frame.width + pipeWidth * 2
        let movePipes = SKAction.moveBy(x: -distanceToMove, y: 0, duration: TimeInterval(0.008 * distanceToMove))
        let removePipes = SKAction.removeFromParent()
        moveAndRemovePipes = SKAction.sequence([movePipes, removePipes])
        
        pipePair.run(moveAndRemovePipes)
        addChild(pipePair)
    }
    
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        if !gameStarted {
            startGame()
        }
        
        bird.physicsBody?.velocity = CGVector(dx: 0, dy: 0)
        bird.physicsBody?.applyImpulse(CGVector(dx: 0, dy: 35))
    }
    
    func didBegin(_ contact: SKPhysicsContact) {
        let firstBody: SKPhysicsBody
        let secondBody: SKPhysicsBody
        
        if contact.bodyA.categoryBitMask < contact.bodyB.categoryBitMask {
            firstBody = contact.bodyA
            secondBody = contact.bodyB
        } else {
            firstBody = contact.bodyB
            secondBody = contact.bodyA
        }
        
        if firstBody.categoryBitMask == PhysicsCategory.bird && secondBody.categoryBitMask == PhysicsCategory.scoreZone {
            score += 1
            scoreLabel.text = "Score: \(score)"
            secondBody.node?.removeFromParent()
            
        } else if firstBody.categoryBitMask == PhysicsCategory.bird && (secondBody.categoryBitMask == PhysicsCategory.pipe || secondBody.categoryBitMask == PhysicsCategory.ground) {
            gameOver()
        }
    }
    
    private func gameOver() {
        removeAllActions()
        enumerateChildNodes(withName: "//*") { node, _ in
            node.removeAllActions()
        }
        // Remove all pipes
        enumerateChildNodes(withName: "pipePair") { node, _ in
            node.removeFromParent()
        }

        bird.physicsBody?.velocity = CGVector(dx: 0, dy: 0)
        bird.physicsBody?.affectedByGravity = false
        
        showRestartLabel()
        gameStarted = false
        resetGame()
    }
    
    private func showRestartLabel() {
        restartLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
        restartLabel.text = "Tap to Restart"
        restartLabel.fontSize = 36
        restartLabel.position = CGPoint(x: frame.midX, y: frame.midY)
        restartLabel.zPosition = 50
        addChild(restartLabel)
    }
    
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        if !gameStarted && restartLabel != nil {
            restartLabel.removeFromParent()
        }
    }
    
    private func startGame() {
        restartLabel?.removeFromParent()
        bird.physicsBody?.affectedByGravity = true

        let spawn = SKAction.run { [weak self] in self?.spawnPipes() }
        let delay = SKAction.wait(forDuration: 2.0)
        let spawnSequence = SKAction.sequence([spawn, delay])
        let spawnForever = SKAction.repeatForever(spawnSequence)
        run(spawnForever)

        gameStarted = true
    }
    
    private func resetGame() {
        score = 0
        scoreLabel.text = "Score: 0"
        
        bird.position = CGPoint(x: frame.width * 0.3, y: frame.midY)
        bird.physicsBody?.velocity = CGVector(dx: 0, dy: 0)
        bird.physicsBody?.affectedByGravity = false
        
        // Remove all pipes
        enumerateChildNodes(withName: "pipePair") { node, _ in
            node.removeFromParent()
        }
        
    }
    
    override func update(_ currentTime: TimeInterval) {
        // bird tilt
    }
}

extension GameScene {
    static func newGameScene() -> GameScene {
        return GameScene(size: UIScreen.main.bounds.size)
    }
}
