{-# LANGUAGE BlockArguments, LexicalNegation, RecordWildCards #-}

module Elm (init', tick, tilClose) where

import Lib
import Types
import Utils

import Raylib.Core
import Raylib.Util.Colors (lightGray, rayWhite, blue)
import Raylib.Core.Textures (imageResize, loadImage, loadTextureFromImage)
import Raylib.Types hiding (Model)

import Linear (V2 (V2))
import Control.Lens ((%~), (&), (.~), (^.), (^?))
import Control.Monad (forM)
import Control.Monad.State (MonadIO (liftIO), MonadState (get, put), StateT)
import qualified Data.Map as M
import Data.List (sort)
import Data.Maybe (fromMaybe)
import System.Directory (listDirectory)

squaretex :: Int -> String -> (Image -> IO Image) -> IO Texture
squaretex l s f =
  loadImage ("./assets/" ++ s ++ ".png") >>= f >>=
  (\p -> imageResize p l l) >>= loadTextureFromImage

loadLevels :: IO [LoadData]
loadLevels = do
  files <- listDirectory "levels"
  forM (sort files) \f -> do
    let file = "levels/" ++ f
    s <- readFile file
    case readLoad s of
      Just s' -> return s'
      Nothing -> fail file

init' :: IO Model
init' = MainM <$> do
  lvls <- loadLevels
  let square' = squaretex tilesLen
  let square = flip square' return
  img0 <- squaretex (playerRad * 2) "ball" return
  img1 <- square "wall"
  img2 <- square "portal"
  img3 <- square "sportal"
  img4 <- squaretex (enemRad * 2) "enemy" return
  img5 <- square "key"
  img6 <- square "chkpt"
  img7 <- square "spike"
  img8 <- square "wall" -- (`imageColorTint` yellow)
  return Persistent {
    _ptex = img0,
    _etex = img4,
    _ktex = img5,
    _tiletex = M.fromList
      [
        ('1', img1),
        ('2', img2),
        ('3', img3),
        ('8', img6),
        ('9', img7),
        ('q', img8)
      ],
    _levels = lvls
  }

tick :: StateT Model IO ()
tick = do
  s <- get
  s'' <- liftIO do
    s' <- sub s
    view' s'
  put s''

sub :: Model -> IO Model
sub i = do
  x <- getKeysDown
  let i1 = upd i AStart
  let i2 = foldr (flip upd . AKey) i1 x -- thanks to https://discord.com/users/1276891525451743295
  return $ upd i2 AEnd

upd :: Model -> Action -> Model
upd m AStart = m & lp.uvel .~ pure 0
upd m (AKey KeyQ) = case m of
  Level (LevelData {_lvlnum = l}) p -> Select l p
  Pause (LevelData {_lvlnum = l}) p -> Select l p
  Select _ _ -> m
  _ -> Select 0 (m^.persistent)
upd m (AKey KeyP) = case m of
  Level l p -> Pause l p
  Pause l p -> Pause l p
  _ -> m
upd m (AKey KeyUp) = m -- this one is questionable. can i move this to move?
  & lp.air .~ True
  & lp.uvel %~ (+ V2 0
    if fromMaybe False $ m^?lp.air
    then 0 else -playerJump)
upd m (AKey KeyDown) = m & lp.uvel %~ (+ V2 0 playerVel)
upd m (AKey KeyLeft) = m & lp.uvel %~ (- V2 playerVel 0)
upd m (AKey KeyRight) = m & lp.uvel %~ (+ V2 playerVel 0)
upd m (AKey KeyX) = MainM (m^.persistent)
upd m (AKey KeyR) = case m^?_LevelData.lvlnum of
  Nothing -> m
  Just x -> Level (tolevel (m^.persistent.levels) x) (m^.persistent)
upd m (AKey _) = m
upd m AEnd = inputted m
-- upd m _ = m

view' :: Model -> IO Model
view' m = do
  beginDrawing
  w <- getScreenWidth
  h <- getScreenHeight
  let wh = fromIntegral <$> V2 w h
  m' <- case m of
    Level (LevelData {..}) p -> do
      -- let cam = smoothCamera ((_player^.ppos) - ((/ 2) <$> wh)) _campos
      beginMode2D Camera2D {
        camera2D'offset = 0,
        camera2D'target = (_player^.ppos) - ((/ 2) <$> wh),
        camera2D'rotation = 0,
        camera2D'zoom = 1
      }
      clearBackground rayWhite
      drawtiles _tilemap (p^.tiletex)
      drawkeys _keys (p^.ktex)
      drawplayer (_player^.ppos) (p^.ptex)
      drawenems (map _epos _enemies) (p^.etex)
      endMode2D
      drawhud _keys
      return m -- & _LevelData.campos .~ cam
    Select i p -> do
      clearBackground lightGray
      x <- drawgui wh (length (p^.levels)) i
      return case x of
        Left i' -> Select i' p
        Right i' -> Level (tolevel (p^.levels) i') p
    MainM p -> do
      clearBackground blue
      x <- drawmain wh
      return if x then Level (tolevel (p^.levels) 0) p else m
    Pause l p -> do
      clearBackground lightGray
      x <- drawpause wh
      return if x then Level l p else m
  endDrawing -- presents frame to user
  return m'
